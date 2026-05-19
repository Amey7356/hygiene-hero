import cors from 'cors';
import express from 'express';
import admin from 'firebase-admin';
import { onRequest } from 'firebase-functions/v2/https';
import { onDocumentCreated, onDocumentUpdated } from 'firebase-functions/v2/firestore';
import { onSchedule } from 'firebase-functions/v2/scheduler';

admin.initializeApp();

const db = admin.firestore();
const app = express();

app.use(cors({ origin: true }));
app.use(express.json());

// --- Middleware ---

async function requireAuth(req, res, next) {
  try {
    const header = req.headers.authorization || '';
    const token = header.startsWith('Bearer ') ? header.slice(7) : '';
    if (!token) {
      return res.status(401).json({ message: 'Missing bearer token' });
    }
    const decoded = await admin.auth().verifyIdToken(token);
    const userDoc = await db.collection('users').doc(decoded.uid).get();
    req.user = {
      uid: decoded.uid,
      role: userDoc.data()?.role || 'citizen',
      name: userDoc.data()?.name || decoded.name || 'User',
      wardId: userDoc.data()?.wardId || 'ward-001',
    };
    next();
  } catch (error) {
    res.status(401).json({ message: 'Invalid token', details: error.message });
  }
}

function requireRole(...roles) {
  return (req, res, next) => {
    if (!req.user || !roles.includes(req.user.role)) {
      return res.status(403).json({ message: 'Forbidden' });
    }
    next();
  };
}

// --- Helpers ---

async function sendPushNotification(userId, title, body, data = {}) {
  const userDoc = await db.collection('users').doc(userId).get();
  const fcmToken = userDoc.data()?.fcmToken;
  if (!fcmToken) return;

  const message = {
    notification: { title, body },
    data: { ...data, click_action: 'FLUTTER_NOTIFICATION_CLICK' },
    token: fcmToken,
  };

  try {
    await admin.messaging().send(message);
    console.log(`Push notification sent to ${userId}`);
  } catch (error) {
    console.error(`Error sending push to ${userId}:`, error);
  }
}

function triage(category = '', description = '') {
  const text = `${category} ${description}`.toLowerCase();
  
  const criticalKeywords = ['school', 'hospital', 'medical', 'sewage', 'dead animal', 'toxic', 'chemical', 'hazard'];
  const highKeywords = ['overflow', 'mosquito', 'blocked', 'urgent', 'smell', 'drainage', 'public path'];
  
  if (criticalKeywords.some(word => text.includes(word))) {
    return {
      aiPriority: 'critical',
      aiScore: 90,
      aiRecommendation: 'Dispatch immediately and require completion proof.'
    };
  }
  if (highKeywords.some(word => text.includes(word))) {
    return {
      aiPriority: 'high',
      aiScore: 70,
      aiRecommendation: 'Assign to a driver in the current shift.'
    };
  }
  return {
    aiPriority: 'medium',
    aiScore: 40,
    aiRecommendation: 'Queue for regular cleanup and monitor updates.'
  };
}

const SLA_LIMITS = {
  critical: 24 * 60 * 60 * 1000, // 24h
  high: 48 * 60 * 60 * 1000,     // 48h
  medium: 72 * 60 * 60 * 1000,   // 72h
};

// --- API Routes ---

app.get('/health', (_req, res) => {
  res.json({ ok: true, service: 'civicflow-api', timestamp: new Date().toISOString() });
});

app.get('/analytics/overview', requireAuth, requireRole('admin'), async (_req, res) => {
  const snapshot = await db.collection('reports').get();
  const reports = snapshot.docs.map(doc => doc.data());

  const total = reports.length;
  const completed = reports.filter(r => r.status === 'completed');
  const slaBreaches = reports.filter(r => r.slaBreached).length;

  const avgResolutionTime = completed.length > 0
    ? completed.reduce((acc, r) => acc + (r.completedAt.toMillis() - r.createdAt.toMillis()), 0) / completed.length
    : 0;

  const result = {
    total,
    reported: reports.filter(r => r.status === 'reported').length,
    assigned: reports.filter(r => r.status === 'assigned').length,
    inProgress: reports.filter(r => r.status === 'in_progress').length,
    completed: completed.length,
    slaBreaches,
    avgResolutionTimeMs: Math.round(avgResolutionTime),
    completionRate: total ? Math.round((completed.length / total) * 100) : 0,
  };

  await db.collection('analytics_cache').doc('overview').set({
    ...result,
    lastUpdated: admin.firestore.FieldValue.serverTimestamp(),
  });

  res.json(result);
});

app.get('/drivers', requireAuth, requireRole('admin'), async (_req, res) => {
  const snapshot = await db.collection('users').where('role', '==', 'driver').get();
  res.json({
    drivers: snapshot.docs.map(doc => ({ id: doc.id, ...doc.data() })),
  });
});

app.get('/reports', requireAuth, async (req, res) => {
  let query = db.collection('reports');
  if (req.user.role === 'citizen') {
    query = query.where('citizenId', '==', req.user.uid);
  } else if (req.user.role === 'driver') {
    query = query.where('driverId', '==', req.user.uid);
  }

  const snapshot = await query.get();
  const reports = snapshot.docs
    .map(doc => ({ id: doc.id, ...doc.data() }))
    .sort((a, b) => (b.createdAt?.toMillis?.() || 0) - (a.createdAt?.toMillis?.() || 0));

  res.json({ reports });
});

app.post('/reports/:id/escalate', requireAuth, requireRole('citizen'), async (req, res) => {
  const reportRef = db.collection('reports').doc(req.params.id);
  const reportDoc = await reportRef.get();
  if (!reportDoc.exists) return res.status(404).json({ message: 'Report not found' });
  
  const report = reportDoc.data();
  if (report.citizenId !== req.user.uid) return res.status(403).json({ message: 'Forbidden' });
  if (report.escalatedAt) return res.status(400).json({ message: 'Already escalated' });

  await reportRef.update({
    aiPriority: 'critical',
    escalatedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // Notify admins
  const admins = await db.collection('users').where('role', '==', 'admin').get();
  const notifications = admins.docs.map(adminDoc => db.collection('notifications').add({
    userId: adminDoc.id,
    reportId: req.params.id,
    title: 'Report Escalated',
    body: `A report has been escalated by the citizen: ${req.params.id}`,
    read: false,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  }));
  await Promise.all(notifications);

  res.json({ message: 'Report escalated' });
});

app.post('/reports/:id/assign', requireAuth, requireRole('admin'), async (req, res) => {
  const { driverId } = req.body;
  if (!driverId) return res.status(400).json({ message: 'driverId is required' });

  const driverDoc = await db.collection('users').doc(driverId).get();
  if (!driverDoc.exists) return res.status(404).json({ message: 'Driver not found' });

  const driver = driverDoc.data();
  const reportRef = db.collection('reports').doc(req.params.id);
  const reportDoc = await reportRef.get();
  if (!reportDoc.exists) return res.status(404).json({ message: 'Report not found' });

  await reportRef.update({
    driverId,
    driverName: driver.name || 'Driver',
    status: 'assigned',
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  const report = reportDoc.data();
  await Promise.all([
    db.collection('notifications').add({
      userId: driverId,
      reportId: req.params.id,
      title: 'New task assigned',
      body: `You were assigned a ${report.category || 'garbage'} cleanup task.`,
      read: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    }),
    sendPushNotification(driverId, 'New task assigned', `You were assigned a ${report.category || 'garbage'} cleanup task.`, { reportId: req.params.id }),
    db.collection('notifications').add({
      userId: report.citizenId,
      reportId: req.params.id,
      title: 'Driver assigned',
      body: `${driver.name || 'A driver'} has been assigned to your report.`,
      read: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    }),
    sendPushNotification(report.citizenId, 'Driver assigned', `${driver.name || 'A driver'} has been assigned to your report.`, { reportId: req.params.id }),
  ]);

  res.json({ message: 'Driver assigned' });
});

app.post('/reports/:id/start', requireAuth, requireRole('driver'), async (req, res) => {
  const reportRef = db.collection('reports').doc(req.params.id);
  const reportDoc = await reportRef.get();
  if (!reportDoc.exists) return res.status(404).json({ message: 'Report not found' });

  const report = reportDoc.data();
  if (report.driverId !== req.user.uid) return res.status(403).json({ message: 'Forbidden' });

  await reportRef.update({
    status: 'in_progress',
    startedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  await db.collection('notifications').add({
    userId: report.citizenId,
    reportId: req.params.id,
    title: 'Cleanup started',
    body: `${req.user.name} has started work on your report.`,
    read: false,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  sendPushNotification(report.citizenId, 'Cleanup started', `${req.user.name} has started work on your report.`, { reportId: req.params.id });

  res.json({ message: 'Task started' });
});

app.post('/reports/:id/complete', requireAuth, requireRole('driver'), async (req, res) => {
  const { proofPhotoUrl } = req.body;
  const reportRef = db.collection('reports').doc(req.params.id);
  const reportDoc = await reportRef.get();
  if (!reportDoc.exists) return res.status(404).json({ message: 'Report not found' });

  const report = reportDoc.data();
  if (report.driverId !== req.user.uid) return res.status(403).json({ message: 'Forbidden' });

  const now = admin.firestore.Timestamp.now();
  const completedWithinSLA = report.slaDeadlineAt ? now.toMillis() <= report.slaDeadlineAt.toMillis() : true;

  await reportRef.update({
    status: 'completed',
    proofPhotoUrl: proofPhotoUrl || null,
    completedAt: now,
    completedWithinSLA,
    updatedAt: now,
  });

  await db.collection('notifications').add({
    userId: report.citizenId,
    reportId: req.params.id,
    title: 'Garbage cleaned',
    body: 'Your report was marked as cleaned.',
    read: false,
    createdAt: now,
  });
  sendPushNotification(report.citizenId, 'Garbage cleaned', 'Your report was marked as cleaned.', { reportId: req.params.id });

  res.json({ message: 'Task completed', completedWithinSLA });
});

app.get('/export/reports', requireAuth, requireRole('admin'), async (req, res) => {
  const snapshot = await db.collection('reports').get();
  const reports = snapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
  
  let csv = 'ID,Citizen,Status,Priority,Category,CreatedAt,CompletedAt,SLA_Breached\n';
  reports.forEach(r => {
    csv += `${r.id},${r.citizenName},${r.status},${r.aiPriority},${r.category},${r.createdAt?.toDate?.()?.toISOString() || ''},${r.completedAt?.toDate?.()?.toISOString() || ''},${r.slaBreached}\n`;
  });

  res.setHeader('Content-Type', 'text/csv');
  res.setHeader('Content-Disposition', 'attachment; filename=reports.csv');
  res.status(200).send(csv);
});

// --- Triggers ---

export const onReportCreated = onDocumentCreated(
  { document: 'reports/{reportId}', region: 'asia-south1' },
  async event => {
    const data = event.data.data();
    const triaged = triage(data.category, data.description);
    
    const createdAt = data.createdAt || admin.firestore.Timestamp.now();
    const slaDeadlineAt = admin.firestore.Timestamp.fromMillis(
      createdAt.toMillis() + (SLA_LIMITS[triaged.aiPriority] || SLA_LIMITS.medium)
    );

    await event.data.ref.update({
      ...triaged,
      slaDeadlineAt,
      slaBreached: false,
      wardId: data.wardId || 'ward-001',
    });
  }
);

export const onReportUpdated = onDocumentUpdated(
  { document: 'reports/{reportId}', region: 'asia-south1' },
  async event => {
    const before = event.data.before.data();
    const after = event.data.after.data();
    
    if (before.status !== after.status) {
      await db.collection('audit_logs').add({
        reportId: event.params.reportId,
        fromStatus: before.status,
        toStatus: after.status,
        changedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      // Reward System
      if (after.status === 'completed' && before.status !== 'completed') {
        const userRef = db.collection('users').doc(after.citizenId);
        const userDoc = await userRef.get();
        if (userDoc.exists) {
          const userData = userDoc.data();
          const basePoints = 10;
          const bonusPoints = after.aiPriority === 'critical' ? 5 : 0;
          const totalEarned = basePoints + bonusPoints;
          
          const newPoints = (userData.points || 0) + totalEarned;
          const newReportsCompleted = (userData.reportsCompleted || 0) + 1;
          
          let badge = userData.badge || 'Bronze';
          if (newReportsCompleted >= 500) badge = 'Platinum';
          else if (newReportsCompleted >= 150) badge = 'Gold';
          else if (newReportsCompleted >= 50) badge = 'Silver';
          
          await userRef.update({
            points: newPoints,
            reportsCompleted: newReportsCompleted,
            badge: badge,
          });

          if (badge !== userData.badge) {
            await db.collection('notifications').add({
              userId: after.citizenId,
              title: 'Badge Earned!',
              body: `Congratulations! You have been promoted to ${badge} tier.`,
              read: false,
              createdAt: admin.firestore.FieldValue.serverTimestamp(),
            });
            sendPushNotification(after.citizenId, 'Badge Earned!', `Congratulations! You have been promoted to ${badge} tier.`);
          }
        }
      }
    }
  }
);

// --- Scheduled Functions ---

export const monitorSLA = onSchedule(
  { schedule: 'every 15 minutes', region: 'asia-south1' },
  async (_event) => {
    const now = admin.firestore.Timestamp.now();
    const snapshot = await db.collection('reports')
      .where('status', 'in', ['reported', 'assigned', 'in_progress'])
      .where('slaBreached', '==', false)
      .where('slaDeadlineAt', '<=', now)
      .get();

    const batch = db.batch();
    snapshot.docs.forEach(doc => {
      batch.update(doc.ref, { slaBreached: true });
    });
    
    await batch.commit();
    console.log(`Flagged ${snapshot.size} SLA breaches.`);
  }
);

export const updateWardScores = onSchedule(
  { schedule: 'every 1 hour', region: 'asia-south1' },
  async (_event) => {
    const wardsSnapshot = await db.collection('ward_scores').get();
    
    for (const wardDoc of wardsSnapshot.docs) {
      const wardId = wardDoc.id;
      const reportsSnapshot = await db.collection('reports').where('wardId', '==', wardId).get();
      const reports = reportsSnapshot.docs.map(doc => doc.data());
      
      if (reports.length === 0) continue;
      
      const resolved = reports.filter(r => r.status === 'completed').length;
      const score = Math.round((resolved / reports.length) * 100);
      
      const categories = {};
      reports.forEach(r => {
        categories[r.category] = (categories[r.category] || 0) + 1;
      });
      const topCategories = Object.entries(categories)
        .sort((a, b) => b[1] - a[1])
        .slice(0, 3)
        .map(e => e[0]);

      await wardDoc.ref.update({
        score,
        topCategories,
        lastUpdated: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
  }
);

export const api = onRequest(
  { cors: true, region: 'asia-south1' },
  app
);
