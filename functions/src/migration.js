const admin = require('firebase-admin');

if (admin.apps.length === 0) {
  admin.initializeApp();
}

const db = admin.firestore();

async function migrateUsers() {
  console.log('Migrating users...');
  const snapshot = await db.collection('users').get();
  const batch = db.batch();
  
  snapshot.docs.forEach(doc => {
    const data = doc.data();
    batch.update(doc.ref, {
      points: data.points ?? 0,
      badge: data.badge ?? 'Bronze',
      reportsCompleted: data.reportsCompleted ?? 0,
      wardId: data.wardId ?? 'ward-001',
      fcmToken: data.fcmToken ?? null,
      preferredLocale: data.preferredLocale ?? 'en',
    });
  });
  
  await batch.commit();
  console.log('Users migration complete.');
}

async function migrateReports() {
  console.log('Migrating reports...');
  const snapshot = await db.collection('reports').get();
  const batch = db.batch();
  
  snapshot.docs.forEach(doc => {
    const data = doc.data();
    batch.update(doc.ref, {
      proofPhotoUrl: data.proofPhotoUrl ?? null,
      startedAt: data.startedAt ?? null,
      escalatedAt: data.escalatedAt ?? null,
      slaBreached: data.slaBreached ?? false,
      slaDeadlineAt: data.slaDeadlineAt ?? null,
      wardId: data.wardId ?? 'ward-001',
      completedWithinSLA: data.completedWithinSLA ?? true,
    });
  });
  
  await batch.commit();
  console.log('Reports migration complete.');
}

async function createInitialCollections() {
  console.log('Creating initial collections...');
  
  // Rewards
  await db.collection('rewards').doc('sample-reward').set({
    title: 'Plant a Tree',
    description: 'Exchange 500 points to plant a tree in your name.',
    pointsCost: 500,
    icon: 'park',
  });
  
  // Ward Scores
  await db.collection('ward_scores').doc('ward-001').set({
    wardName: 'Ward 1',
    score: 85,
    lastUpdated: admin.firestore.FieldValue.serverTimestamp(),
    topCategories: ['Plastic', 'Organic', 'Paper'],
  });
  
  console.log('Initial collections created.');
}

async function seedDemoData() {
  console.log('Seeding demo data...');
  
  // Create Demo Users
  const users = [
    { uid: 'admin-1', name: 'Admin User', email: 'admin@hygiene.hero', role: 'admin' },
    { uid: 'driver-1', name: 'Rajesh Driver', email: 'rajesh@hygiene.hero', role: 'driver', phone: '9876543210' },
    { uid: 'driver-2', name: 'Amit Driver', email: 'amit@hygiene.hero', role: 'driver', phone: '9876543211' },
    { uid: 'citizen-1', name: 'Sonal Citizen', email: 'sonal@hygiene.hero', role: 'citizen', points: 450, badge: 'Silver' },
  ];

  for (const u of users) {
    await db.collection('users').doc(u.uid).set({
      ...u,
      isActive: true,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }

  // Create 100+ Reports
  const categories = ['Mixed Waste', 'Plastic', 'Wet Waste', 'Drain Blockage', 'Medical', 'Construction', 'Electronic', 'Dead Animal'];
  const statuses = ['reported', 'assigned', 'in_progress', 'completed'];
  const priorities = ['critical', 'high', 'medium'];
  
  const batch = db.batch();
  for (let i = 0; i < 110; i++) {
    const reportId = `report-${i}`;
    const status = statuses[Math.floor(Math.random() * statuses.length)];
    const priority = priorities[Math.floor(Math.random() * priorities.length)];
    const category = categories[Math.floor(Math.random() * categories.length)];
    
    // Random dates in the last 6 months
    const createdAt = new Date();
    createdAt.setDate(createdAt.getDate() - Math.floor(Math.random() * 180));
    
    const reportRef = db.collection('reports').doc(reportId);
    batch.set(reportRef, {
      citizenId: 'citizen-1',
      citizenName: 'Sonal Citizen',
      driverId: status !== 'reported' ? 'driver-1' : null,
      driverName: status !== 'reported' ? 'Rajesh Driver' : null,
      status: status,
      aiPriority: priority,
      category: category,
      address: `Location ${i}, Ward 1, City`,
      location: new admin.firestore.GeoPoint(16.7050 + (Math.random() - 0.5) * 0.1, 74.2433 + (Math.random() - 0.5) * 0.1),
      createdAt: admin.firestore.Timestamp.fromDate(createdAt),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      completedAt: status === 'completed' ? admin.firestore.FieldValue.serverTimestamp() : null,
      description: 'Demo report generated for testing.',
    });

    if (i % 50 === 0 && i > 0) {
      await batch.commit();
      // Start a new batch
    }
  }
  await batch.commit();

  console.log('Demo data seeded successfully.');
}

async function runMigration() {
  try {
    await migrateUsers();
    await migrateReports();
    await createInitialCollections();
    await seedDemoData();
    console.log('All migrations and seeding completed successfully.');
  } catch (error) {
    console.error('Migration failed:', error);
  }
}

module.exports = { runMigration };

if (require.main === module) {
  runMigration();
}
