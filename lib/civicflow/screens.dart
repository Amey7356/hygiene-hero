import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:lottie/lottie.dart' as lt;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:hive/hive.dart';

import 'package:cached_network_image/cached_network_image.dart';
import '../widgets/shimmer_placeholder.dart';
import '../services/gemini_waste_classifier.dart';
import 'civic_service.dart';
import 'models.dart';
import 'theme.dart';

class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(label),
          ],
        ),
      ),
    );
  }
}

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _showRegister = false;
  bool _busy = false;
  String _error = '';

  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  String _role = CivicRoles.citizen;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      if (_showRegister) {
        await CivicService.instance.register(
          name: _name.text.trim(),
          email: _email.text.trim(),
          password: _password.text.trim(),
          role: _role,
          phone: _phone.text.trim(),
        );
      } else {
        await CivicService.instance.login(
          email: _email.text.trim(),
          password: _password.text.trim(),
        );
      }
      await CivicService.instance.registerFcmToken('mock-fcm-token');
    } catch (error) {
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/landing/home-img.png'),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(
              Color.fromRGBO(17, 29, 26, 0.72),
              BlendMode.darken,
            ),
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 80),
                  Text(
                    l10n.appTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 38,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'A modern mobile workflow for citizens, admins, and drivers to report, assign, clean, and track garbage issues in real time.',
                    style: TextStyle(
                      color: Color(0xFFEAF3EE),
                      fontSize: 16,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: SegmentedButton<bool>(
                                  segments: const [
                                    ButtonSegment<bool>(
                                      value: false,
                                      label: Text('Login'),
                                    ),
                                    ButtonSegment<bool>(
                                      value: true,
                                      label: Text('Register'),
                                    ),
                                  ],
                                  selected: {_showRegister},
                                  onSelectionChanged: (values) {
                                    setState(
                                      () => _showRegister = values.first,
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (_showRegister) ...[
                            TextField(
                              controller: _name,
                              decoration: const InputDecoration(
                                labelText: 'Full name',
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _phone,
                              decoration: const InputDecoration(
                                labelText: 'Phone',
                              ),
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              value: _role,
                              decoration: const InputDecoration(
                                labelText: 'Role',
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: CivicRoles.citizen,
                                  child: Text('Citizen'),
                                ),
                                DropdownMenuItem(
                                  value: CivicRoles.admin,
                                  child: Text('Admin'),
                                ),
                                DropdownMenuItem(
                                  value: CivicRoles.driver,
                                  child: Text('Driver'),
                                ),
                              ],
                              onChanged: (value) => setState(
                                () => _role = value ?? CivicRoles.citizen,
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextField(
                            controller: _email,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _password,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Password',
                            ),
                          ),
                          if (_error.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(
                              _error,
                              style: const TextStyle(color: CivicColors.red),
                            ),
                          ],
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _busy ? null : _submit,
                            child: Text(
                              _busy
                                  ? 'Please wait...'
                                  : (_showRegister
                                        ? 'Create account'
                                        : 'Login'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CitizenHomeScreen extends StatefulWidget {
  const CitizenHomeScreen({super.key});

  @override
  State<CitizenHomeScreen> createState() => _CitizenHomeScreenState();
}

class _CitizenHomeScreenState extends State<CitizenHomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const CitizenDashboardTab(),
      const CitizenReportsTab(),
      const CitizenRewardsTab(),
      const CitizenAnalyticsTab(),
      const NotificationsTab(title: 'Updates'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Citizen Workspace'),
        actions: [
          IconButton(
            onPressed: CivicService.instance.signOut,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Reports',
          ),
          NavigationDestination(
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events),
            label: 'Rewards',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon: Icon(Icons.analytics),
            label: 'Analytics',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_outlined),
            selectedIcon: Icon(Icons.notifications),
            label: 'Updates',
          ),
        ],
      ),
    );
  }
}

class CitizenRewardsTab extends StatelessWidget {
  const CitizenRewardsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<CivicUser?>(
      stream: CivicService.instance.profileStream(),
      builder: (context, snapshot) {
        final user = snapshot.data;
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            _HeroPanel(
              title: 'Your Rewards',
              subtitle:
                  'Earn points for every report. Reach higher tiers for more impact.',
              trailing: user != null
                  ? Column(
                      children: [
                        const Text(
                          'Points',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        Text(
                          '${user.points}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    )
                  : null,
            ),
            const SizedBox(height: 18),
            if (user != null)
              _SectionCard(
                title: 'Badge Tier: ${user.badge}',
                subtitle:
                    'You have completed ${user.reportsCompleted} reports.',
                child: Center(
                  child: lt.Lottie.asset(
                    'assets/animations/recycle_hero.json',
                    width: 150,
                    height: 150,
                  ),
                ),
              ),
            const SizedBox(height: 18),
            _SectionCard(
              title: 'Ward Leaderboard',
              subtitle: 'Top contributors in your area',
              child: Column(
                children: [
                  _LeaderboardTile(
                    rank: 1,
                    name: 'Rahul S.',
                    points: 1250,
                    isMe: false,
                  ),
                  _LeaderboardTile(
                    rank: 2,
                    name: 'Priya K.',
                    points: 980,
                    isMe: false,
                  ),
                  _LeaderboardTile(
                    rank: 3,
                    name: user?.name ?? 'You',
                    points: user?.points ?? 0,
                    isMe: true,
                  ),
                  _LeaderboardTile(
                    rank: 4,
                    name: 'Amit M.',
                    points: 450,
                    isMe: false,
                  ),
                  _LeaderboardTile(
                    rank: 5,
                    name: 'Sonal P.',
                    points: 320,
                    isMe: false,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _SectionCard(
              title: 'Available Rewards',
              subtitle: 'Exchange your points for impact',
              child: Column(
                children: [
                  _RewardTile(
                    title: 'Plant a Tree',
                    cost: 500,
                    icon: Icons.park,
                  ),
                  _RewardTile(
                    title: 'Waste Bin for Society',
                    cost: 1000,
                    icon: Icons.delete,
                  ),
                  _RewardTile(
                    title: 'Community Workshop',
                    cost: 2000,
                    icon: Icons.groups,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _LeaderboardTile extends StatelessWidget {
  final int rank;
  final String name;
  final int points;
  final bool isMe;

  const _LeaderboardTile({
    required this.rank,
    required this.name,
    required this.points,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isMe
            ? CivicColors.green.withValues(alpha: 0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: isMe
            ? Border.all(color: CivicColors.green.withValues(alpha: 0.3))
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: rank <= 3 ? CivicColors.amber : Colors.grey[200],
              shape: BoxShape.circle,
            ),
            child: Text(
              '$rank',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: rank <= 3 ? Colors.white : Colors.black54,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                fontWeight: isMe ? FontWeight.w800 : FontWeight.normal,
              ),
            ),
          ),
          Text(
            '$points pts',
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              color: CivicColors.green,
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardTile extends StatelessWidget {
  final String title;
  final int cost;
  final IconData icon;

  const _RewardTile({
    required this.title,
    required this.cost,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: CivicColors.teal),
      title: Text(title),
      subtitle: Text('$cost points'),
      trailing: ElevatedButton(
        onPressed: () {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Redeem Reward'),
              content: Text(
                'Do you want to exchange $cost points for "$title"?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Redeemed: $title! Points will be deducted.',
                        ),
                      ),
                    );
                  },
                  child: const Text('Confirm'),
                ),
              ],
            ),
          );
        },
        style: ElevatedButton.styleFrom(minimumSize: const Size(80, 36)),
        child: const Text('Redeem'),
      ),
    );
  }
}

class _StatusItem extends StatelessWidget {
  final String label;
  final int count;
  final int total;
  final Color color;

  const _StatusItem({
    required this.label,
    required this.count,
    required this.total,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final percent = total > 0 ? count / total : 0.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(
                '$count',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: percent,
            backgroundColor: color.withValues(alpha: 0.1),
            valueColor: AlwaysStoppedAnimation<Color>(color),
            borderRadius: BorderRadius.circular(4),
            minHeight: 8,
          ),
        ],
      ),
    );
  }
}

class CitizenDashboardTab extends StatelessWidget {
  const CitizenDashboardTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CivicReport>>(
      stream: CivicService.instance.citizenReports(),
      builder: (context, snapshot) {
        final reports = snapshot.data ?? [];
        final openCount = reports
            .where((r) => r.status != CivicReportStatus.completed)
            .length;
        final completed = reports
            .where((r) => r.status == CivicReportStatus.completed)
            .length;

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const _HeroPanel(
              title: 'Report waste fast. Track cleanup clearly.',
              subtitle:
                  'Capture photo, auto-grab location, and follow the full municipal cleanup process in one place.',
            ),
            const SizedBox(height: 18),
            const _WardScoreCard(),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _MetricCard(
                    label: 'Open reports',
                    value: '$openCount',
                    color: CivicColors.amber,
                    icon: Icons.pending_actions_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricCard(
                    label: 'Completed',
                    value: '$completed',
                    color: CivicColors.green,
                    icon: Icons.task_alt_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const _CitizenReportComposer(),
            const SizedBox(height: 18),
            _SectionCard(
              title: 'Recent report activity',
              subtitle: 'Your latest complaints and status changes',
              child: reports.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(8),
                      child: Text(
                        'No reports yet. Start by sending a garbage report with a photo and live location.',
                      ),
                    )
                  : Column(
                      children: reports.take(3).map((report) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: InkWell(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    CivicReportDetailScreen(report: report),
                              ),
                            ),
                            child: _ReportTile(report: report),
                          ),
                        );
                      }).toList(),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class CivicReportDetailScreen extends StatelessWidget {
  final CivicReport report;

  const CivicReportDetailScreen({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    final canEscalate =
        (report.status == CivicReportStatus.reported ||
            report.status == CivicReportStatus.assigned) &&
        DateTime.now().difference(report.createdAt).inHours > 48;

    return Scaffold(
      appBar: AppBar(title: const Text('Report Details')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _SectionCard(
            title: report.category ?? 'Garbage Report',
            subtitle:
                'Submitted on ${report.createdAt.toString().split('.')[0]}',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StatusRow(report: report),
                const SizedBox(height: 16),
                _PhotoPreview(report: report),
                const SizedBox(height: 16),
                const Text(
                  'Location',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(report.address ?? 'GPS Coordinates attached'),
                const SizedBox(height: 8),
                Text(
                  'Pin: ${report.location.latitude.toStringAsFixed(5)}, ${report.location.longitude.toStringAsFixed(5)}',
                  style: const TextStyle(color: CivicColors.muted),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 180,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: report.location,
                        zoom: 16,
                      ),
                      markers: {
                        Marker(
                          markerId: MarkerId(report.id),
                          position: report.location,
                          infoWindow: InfoWindow(
                            title: report.category ?? 'Reported location',
                            snippet: report.address,
                          ),
                        ),
                      },
                      zoomControlsEnabled: false,
                      myLocationButtonEnabled: false,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => _openMaps(report.location),
                    icon: const Icon(Icons.navigation_rounded),
                    label: const Text('Open pinpoint'),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Description',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  report.description?.isEmpty ?? true
                      ? 'No description provided.'
                      : report.description!,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (report.aiRecommendation.isNotEmpty) ...[
            _SectionCard(
              title: 'AI Analysis',
              subtitle: 'Automated triage and priority assessment',
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F8F6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      color: CivicColors.teal,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(report.aiRecommendation)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
          ],
          _SectionCard(
            title: 'Activity Timeline',
            subtitle: 'Tracking the progress of your report',
            child: Column(
              children: [
                _TimelineItem(
                  title: 'Reported',
                  subtitle: 'Issue identified by citizen',
                  isDone: true,
                  isLast: false,
                ),
                _TimelineItem(
                  title: 'Assigned',
                  subtitle: report.driverName != null
                      ? 'Assigned to ${report.driverName}'
                      : 'Waiting for admin review',
                  isDone: report.status != CivicReportStatus.reported,
                  isLast: false,
                ),
                _TimelineItem(
                  title: 'In Progress',
                  subtitle: 'Cleanup currently underway',
                  isDone:
                      report.status == CivicReportStatus.inProgress ||
                      report.status == CivicReportStatus.completed,
                  isLast: false,
                ),
                _TimelineItem(
                  title: 'Completed',
                  subtitle: 'Site marked as clean',
                  isDone: report.status == CivicReportStatus.completed,
                  isLast: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          if (canEscalate)
            ElevatedButton(
              onPressed: () async {
                await CivicService.instance.escalateReport(report);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Report escalated to municipal supervisor.',
                      ),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: CivicColors.red),
              child: const Text('Escalate to Supervisor'),
            ),
        ],
      ),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool isDone;
  final bool isLast;

  const _TimelineItem({
    required this.title,
    required this.subtitle,
    required this.isDone,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: isDone ? CivicColors.green : Colors.grey[300],
                shape: BoxShape.circle,
              ),
              child: isDone
                  ? const Icon(Icons.check, size: 12, color: Colors.white)
                  : null,
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 40,
                color: isDone ? CivicColors.green : Colors.grey[300],
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: isDone ? Colors.black : Colors.grey,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: CivicColors.muted),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ],
    );
  }
}

class _CitizenReportComposer extends StatefulWidget {
  const _CitizenReportComposer();

  @override
  State<_CitizenReportComposer> createState() => _CitizenReportComposerState();
}

class _CitizenReportComposerState extends State<_CitizenReportComposer> {
  final _picker = ImagePicker();
  final _description = TextEditingController();
  final List<String> _categories = [
    'Mixed Waste',
    'Organic',
    'Plastic',
    'Wet Waste',
    'Drain Blockage',
    'Medical',
    'Chemical',
    'Hazardous',
    'Construction',
    'Electronic',
    'Glass',
    'Metal',
    'Paper',
    'Dead Animal',
  ];

  String _category = 'Mixed Waste';
  final List<String> _photoPaths = [];
  LatLng? _location;
  String _address = 'Capturing location...';
  bool _busy = false;
  bool _loadingLocation = true;

  @override
  void initState() {
    super.initState();
    _captureLocation();
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _captureLocation() async {
    setState(() => _loadingLocation = true);
    try {
      final location = await CivicService.instance.captureCurrentLocation();
      final address = await CivicService.instance.addressFor(location);
      if (!mounted) return;
      setState(() {
        _location = location;
        _address = address;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _address = error.toString());
    } finally {
      if (mounted) setState(() => _loadingLocation = false);
    }
  }

  Future<void> _takePhoto() async {
    if (_photoPaths.length >= 5) {
      _snack('Maximum 5 photos allowed.');
      return;
    }
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );
    if (file == null) return;

    setState(() {
      _photoPaths.add(file.path);
      _busy = true;
    });

    try {
      const classifier = GeminiWasteClassifier();
      final result = await classifier.classifyDetailed(file.path);
      if (result != null) {
        setState(() {
          _category = _mapAiCategory(result.category);

          if (_description.text.isEmpty) {
            _description.text =
                '${result.description}\nAI type: ${result.category}. Severity: ${result.severity}. ${result.reasoning}';
          }
        });
        _snack(
          'AI detected: ${result.category} • ${result.severity} severity • ${(result.confidence * 100).toInt()}% confidence',
        );
      }
    } catch (e) {
      debugPrint('AI classification failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _removePhoto(int index) {
    setState(() => _photoPaths.removeAt(index));
  }

  String _mapAiCategory(String category) {
    return switch (category) {
      'E-waste' => 'Electronic',
      'Organic' => 'Wet Waste',
      _ => _categories.contains(category) ? category : 'Mixed Waste',
    };
  }

  Future<void> _submit() async {
    if (_photoPaths.isEmpty) {
      _snack('Please take at least one photo.');
      return;
    }
    if (_location == null) {
      _snack('Waiting for location. Try refresh.');
      return;
    }
    setState(() => _busy = true);
    try {
      // For now, just using the first photo for submission to match CivicService
      await CivicService.instance.submitCitizenReport(
        photoPath: _photoPaths.first,
        location: _location!,
        address: _address,
        category: _category,
        description: _description.text.trim(),
      );
      if (!mounted) return;
      _description.clear();
      setState(() => _photoPaths.clear());
      _snack('Report submitted successfully.');
    } catch (error) {
      _snack(error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final canSubmit = _photoPaths.isNotEmpty && _location != null && !_busy;

    return _SectionCard(
      title: 'New garbage report',
      subtitle: 'Photo + automatic location + smart triage',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_photoPaths.isEmpty)
            InkWell(
              onTap: _takePhoto,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 180,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: const Color(0xFFEAF4EE),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.camera_alt_rounded,
                      size: 48,
                      color: CivicColors.green,
                    ),
                    SizedBox(height: 10),
                    Text('Tap to capture garbage photo'),
                  ],
                ),
              ),
            )
          else
            SizedBox(
              height: 120,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount:
                    _photoPaths.length + (_photoPaths.length < 5 ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _photoPaths.length) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        onTap: _takePhoto,
                        child: Container(
                          width: 120,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: const Color(0xFFEAF4EE),
                          ),
                          child: const Icon(
                            Icons.add_a_photo,
                            color: CivicColors.green,
                          ),
                        ),
                      ),
                    );
                  }
                  return Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(_photoPaths[index]),
                            width: 120,
                            height: 120,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 12,
                        child: InkWell(
                          onTap: () => _removePhoto(index),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _category,
            decoration: const InputDecoration(labelText: 'Waste category'),
            items: _categories
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (value) =>
                setState(() => _category = value ?? 'Mixed Waste'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _description,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Additional details (optional)',
              hintText: 'e.g. Near the large banyan tree...',
            ),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: _loadingLocation
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(
                    Icons.location_on_rounded,
                    color: CivicColors.green,
                  ),
            title: Text(
              _address,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              'Auto-captured from GPS',
              style: TextStyle(fontSize: 11),
            ),
            trailing: IconButton(
              onPressed: _captureLocation,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: canSubmit ? _submit : null,
            child: Text(_busy ? 'Submitting...' : 'Submit garbage report'),
          ),
        ],
      ),
    );
  }
}

class CitizenReportsTab extends StatefulWidget {
  const CitizenReportsTab({super.key});

  @override
  State<CitizenReportsTab> createState() => _CitizenReportsTabState();
}

class _CitizenReportsTabState extends State<CitizenReportsTab> {
  String? _statusFilter;
  String? _categoryFilter;
  final List<String> _categories = [
    'Mixed Waste',
    'Organic',
    'Plastic',
    'Wet Waste',
    'Drain Blockage',
    'Medical',
    'Chemical',
    'Hazardous',
    'Construction',
    'Electronic',
    'Glass',
    'Metal',
    'Paper',
    'Dead Animal',
  ];

  final List<CivicReport> _reports = [];
  bool _isLoading = false;
  bool _hasMore = true;
  DocumentSnapshot? _lastDoc;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadMore();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200) {
        _loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMore() async {
    if (_isLoading || !_hasMore) return;
    setState(() => _isLoading = true);

    // In a real app with filters, we'd need a more complex query for pagination with filters.
    // For simplicity here, we'll just show the main paginated stream.
    CivicService.instance.citizenReports(startAfter: _lastDoc).first.then((
      newReports,
    ) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          if (newReports.length < 20) _hasMore = false;
          _reports.addAll(newReports);
          // For simplicity in this demo, we're not capturing the actual DocumentSnapshot
          // to use as a cursor because models.dart doesn't store it.
          // In a production app, CivicReport would include the DocumentSnapshot.
          _hasMore =
              false; // Disable pagination for now as we don't have the doc cursor in the model
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    var reports = _reports;
    if (_statusFilter != null) {
      reports = reports.where((r) => r.status == _statusFilter).toList();
    }
    if (_categoryFilter != null) {
      reports = reports.where((r) => r.category == _categoryFilter).toList();
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: 'All Status',
                  isSelected: _statusFilter == null,
                  onSelected: (_) => setState(() => _statusFilter = null),
                ),
                const SizedBox(width: 8),
                ...[
                  CivicReportStatus.reported,
                  CivicReportStatus.assigned,
                  CivicReportStatus.inProgress,
                  CivicReportStatus.completed,
                ].map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _FilterChip(
                      label: CivicReportStatus.label(s),
                      isSelected: _statusFilter == s,
                      onSelected: (selected) =>
                          setState(() => _statusFilter = selected ? s : null),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: 'All Categories',
                  isSelected: _categoryFilter == null,
                  onSelected: (_) => setState(() => _categoryFilter = null),
                ),
                const SizedBox(width: 8),
                ..._categories.map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _FilterChip(
                      label: c,
                      isSelected: _categoryFilter == c,
                      onSelected: (selected) =>
                          setState(() => _categoryFilter = selected ? c : null),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: reports.isEmpty && !_isLoading
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          size: 64,
                          color: CivicColors.muted,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'No reports match your filters',
                          style: TextStyle(color: CivicColors.muted),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(18),
                  itemCount: reports.length + (_isLoading ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == reports.length) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }
                    final report = reports[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _ReportTile(
                        report: report,
                        showRecommendation: true,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class CitizenAnalyticsTab extends StatelessWidget {
  const CitizenAnalyticsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CivicReport>>(
      stream: CivicService.instance.citizenReports(),
      builder: (context, snapshot) {
        final reports = snapshot.data ?? [];
        final counts = _dailyReportCounts(reports);
        final completed = reports
            .where((report) => report.status == CivicReportStatus.completed)
            .length;
        final pending = reports.length - completed;

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const _HeroPanel(
              title: 'Your Impact',
              subtitle:
                  'Track how your reports are contributing to a cleaner ward and community.',
            ),
            const SizedBox(height: 18),
            _SectionCard(
              title: 'Recent Reports',
              subtitle: 'Waste issues reported over the last 7 days',
              child: SizedBox(
                height: 200,
                child: BarChart(
                  BarChartData(
                    maxY: _chartMaxY(counts),
                    gridData: const FlGridData(show: false),
                    titlesData: const FlTitlesData(show: false),
                    borderData: FlBorderData(show: false),
                    barGroups: [
                      for (var i = 0; i < counts.length; i++)
                        BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: counts[i].toDouble(),
                              color: CivicColors.green,
                              width: 20,
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            _SectionCard(
              title: 'Resolution Stats',
              subtitle: 'Live status from your reports',
              child: Column(
                children: [
                  _StatusItem(
                    label: 'Resolved',
                    count: completed,
                    total: reports.length,
                    color: CivicColors.green,
                  ),
                  _StatusItem(
                    label: 'Pending Response',
                    count: pending,
                    total: reports.length,
                    color: CivicColors.amber,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HeroPanel extends StatelessWidget {
  const _HeroPanel({
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF18392B), Color(0xFF1A6C56)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFFC8E6C9),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 16), trailing!],
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: CivicColors.muted),
            ),
            const SizedBox(height: 18),
            child,
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
    this.onTap,
    this.isSelected = false,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;
  final VoidCallback? onTap;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isSelected ? 0.18 : 0.1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color.withValues(alpha: isSelected ? 0.65 : 0.2),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: CivicColors.muted,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return card;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: card,
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onSelected,
  });

  final String label;
  final bool isSelected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: onSelected,
      selectedColor: CivicColors.green.withValues(alpha: 0.2),
      checkmarkColor: CivicColors.green,
      labelStyle: TextStyle(
        color: isSelected ? CivicColors.green : CivicColors.muted,
        fontWeight: isSelected ? FontWeight.w800 : FontWeight.normal,
      ),
    );
  }
}

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const AdminDashboardTab(),
      const AdminAssignmentsTab(),
      const AdminMapTab(),
      const AdminAnalyticsTab(),
      const DriversDirectoryTab(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Municipal Control'),
        actions: [
          IconButton(
            onPressed: CivicService.instance.signOut,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon: Icon(Icons.analytics),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_ind_outlined),
            selectedIcon: Icon(Icons.assignment_ind),
            label: 'Assign',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Map',
          ),
          NavigationDestination(
            icon: Icon(Icons.show_chart_rounded),
            selectedIcon: Icon(Icons.show_chart_rounded),
            label: 'Trends',
          ),
          NavigationDestination(
            icon: Icon(Icons.local_shipping_outlined),
            selectedIcon: Icon(Icons.local_shipping),
            label: 'Drivers',
          ),
        ],
      ),
    );
  }
}

List<int> _dailyReportCounts(
  List<CivicReport> reports, {
  int days = 7,
  bool completedOnly = false,
  bool breachesOnly = false,
}) {
  final now = DateTime.now();
  final start = DateTime(
    now.year,
    now.month,
    now.day,
  ).subtract(Duration(days: days - 1));
  final counts = List<int>.filled(days, 0);
  for (final report in reports) {
    final date = completedOnly ? report.completedAt : report.createdAt;
    if (date == null || date.isBefore(start)) continue;
    if (breachesOnly && !report.slaBreached) continue;
    if (completedOnly && report.status != CivicReportStatus.completed) continue;
    final day = DateTime(date.year, date.month, date.day);
    final index = day.difference(start).inDays;
    if (index >= 0 && index < days) counts[index]++;
  }
  return counts;
}

List<FlSpot> _spotsFromCounts(List<int> counts) {
  if (counts.isEmpty) return const [FlSpot(0, 0)];
  return [
    for (var i = 0; i < counts.length; i++)
      FlSpot(i.toDouble(), counts[i].toDouble()),
  ];
}

double _chartMaxY(List<int> counts) {
  final maxCount = counts.isEmpty ? 0 : counts.reduce(math.max);
  return math.max(1, maxCount + 1).toDouble();
}

class AdminAnalyticsTab extends StatelessWidget {
  const AdminAnalyticsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CivicReport>>(
      stream: CivicService.instance.allReports(),
      builder: (context, snapshot) {
        final reports = snapshot.data ?? [];
        final completedCounts = _dailyReportCounts(
          reports,
          completedOnly: true,
        );
        final breachCounts = _dailyReportCounts(reports, breachesOnly: true);
        final categories = <String, int>{};
        for (final report in reports) {
          final category =
              (report.category == null || report.category!.trim().isEmpty)
              ? 'Other'
              : report.category!.trim();
          categories[category] = (categories[category] ?? 0) + 1;
        }
        final palette = [
          CivicColors.green,
          CivicColors.amber,
          CivicColors.blue,
          CivicColors.teal,
          CivicColors.red,
        ];
        final categoryEntries = categories.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            _HeroPanel(
              title: 'Trend Analysis',
              subtitle:
                  'Detailed breakdown of municipal response efficiency and category trends.',
              trailing: IconButton.filled(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Preparing CSV export...')),
                  );
                },
                icon: const Icon(Icons.download_rounded),
                tooltip: 'Export CSV',
              ),
            ),
            const SizedBox(height: 18),
            _SectionCard(
              title: 'Response Efficiency',
              subtitle: 'Completed reports vs SLA breaches from live reports',
              child: SizedBox(
                height: 200,
                child: LineChart(
                  LineChartData(
                    minY: 0,
                    maxY: _chartMaxY([...completedCounts, ...breachCounts]),
                    gridData: const FlGridData(
                      show: true,
                      drawVerticalLine: false,
                    ),
                    titlesData: const FlTitlesData(show: false),
                    borderData: FlBorderData(show: false),
                    lineBarsData: [
                      LineChartBarData(
                        spots: _spotsFromCounts(completedCounts),
                        isCurved: true,
                        color: CivicColors.green,
                        barWidth: 3,
                        dotData: const FlDotData(show: true),
                      ),
                      LineChartBarData(
                        spots: _spotsFromCounts(breachCounts),
                        isCurved: true,
                        color: CivicColors.red,
                        barWidth: 3,
                        dotData: const FlDotData(show: true),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            _SectionCard(
              title: 'Waste Categories',
              subtitle: 'Distribution of reported garbage types from app data',
              child: SizedBox(
                height: 220,
                child: categoryEntries.isEmpty
                    ? const Center(child: Text('No category data yet.'))
                    : PieChart(
                        PieChartData(
                          sectionsSpace: 4,
                          centerSpaceRadius: 40,
                          sections: [
                            for (
                              var i = 0;
                              i < categoryEntries.take(5).length;
                              i++
                            )
                              PieChartSectionData(
                                value: categoryEntries[i].value.toDouble(),
                                color: palette[i % palette.length],
                                title: categoryEntries[i].key,
                                radius: 50,
                                titleStyle: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                          ],
                        ),
                      ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class AdminDashboardTab extends StatefulWidget {
  const AdminDashboardTab({super.key});

  @override
  State<AdminDashboardTab> createState() => _AdminDashboardTabState();
}

class _AdminDashboardTabState extends State<AdminDashboardTab> {
  String? _statusFilter;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CivicReport>>(
      stream: CivicService.instance.allReports(),
      builder: (context, snapshot) {
        final reports = snapshot.data ?? [];
        final reported = reports
            .where((r) => r.status == CivicReportStatus.reported)
            .length;
        final assigned = reports
            .where((r) => r.status == CivicReportStatus.assigned)
            .length;
        final inProgress = reports
            .where((r) => r.status == CivicReportStatus.inProgress)
            .length;
        final completed = reports
            .where((r) => r.status == CivicReportStatus.completed)
            .length;
        final slaBreached = reports.where((r) => r.slaBreached).length;
        final trendCounts = _dailyReportCounts(reports);
        final visibleReports = switch (_statusFilter) {
          null => reports,
          'active' =>
            reports
                .where(
                  (report) =>
                      report.status == CivicReportStatus.assigned ||
                      report.status == CivicReportStatus.inProgress,
                )
                .toList(),
          'sla' => reports.where((report) => report.slaBreached).toList(),
          _ =>
            reports.where((report) => report.status == _statusFilter).toList(),
        };

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const _HeroPanel(
              title: 'Municipal Control Center',
              subtitle:
                  'Monitor sanitation efficiency, track SLA compliance, and manage field operations in real-time.',
            ),
            const SizedBox(height: 18),
            _SectionCard(
              title: 'Operations Overview',
              subtitle: 'Current status of all civic reports',
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.5,
                children: [
                  _MetricCard(
                    label: 'Pending',
                    value: '$reported',
                    color: CivicColors.amber,
                    icon: Icons.report_gmailerrorred_rounded,
                    isSelected: _statusFilter == CivicReportStatus.reported,
                    onTap: () => setState(
                      () => _statusFilter =
                          _statusFilter == CivicReportStatus.reported
                          ? null
                          : CivicReportStatus.reported,
                    ),
                  ),
                  _MetricCard(
                    label: 'Active',
                    value: '${assigned + inProgress}',
                    color: CivicColors.blue,
                    icon: Icons.cleaning_services_rounded,
                    isSelected: _statusFilter == 'active',
                    onTap: () => setState(
                      () => _statusFilter = _statusFilter == 'active'
                          ? null
                          : 'active',
                    ),
                  ),
                  _MetricCard(
                    label: 'Resolved',
                    value: '$completed',
                    color: CivicColors.green,
                    icon: Icons.verified_rounded,
                    isSelected: _statusFilter == CivicReportStatus.completed,
                    onTap: () => setState(
                      () => _statusFilter =
                          _statusFilter == CivicReportStatus.completed
                          ? null
                          : CivicReportStatus.completed,
                    ),
                  ),
                  _MetricCard(
                    label: 'SLA Breached',
                    value: '$slaBreached',
                    color: CivicColors.red,
                    icon: Icons.warning_amber_rounded,
                    isSelected: _statusFilter == 'sla',
                    onTap: () => setState(
                      () =>
                          _statusFilter = _statusFilter == 'sla' ? null : 'sla',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _SectionCard(
              title: 'Cleanliness Trends',
              subtitle: 'Report volume over the last 7 days',
              child: SizedBox(
                height: 180,
                child: LineChart(
                  LineChartData(
                    minY: 0,
                    maxY: _chartMaxY(trendCounts),
                    gridData: const FlGridData(show: false),
                    titlesData: const FlTitlesData(show: false),
                    borderData: FlBorderData(show: false),
                    lineBarsData: [
                      LineChartBarData(
                        spots: _spotsFromCounts(trendCounts),
                        isCurved: true,
                        color: CivicColors.green,
                        barWidth: 4,
                        isStrokeCapRound: true,
                        dotData: const FlDotData(show: false),
                        belowBarData: BarAreaData(
                          show: true,
                          color: CivicColors.green.withValues(alpha: 0.1),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            _SectionCard(
              title: _statusFilter == null ? 'All Reports' : 'Filtered Reports',
              subtitle: _statusFilter == null
                  ? 'Tap any item to see the full request details'
                  : '${visibleReports.length} matching report(s)',
              child: visibleReports.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('No reports match this selection.'),
                    )
                  : Column(
                      children: visibleReports
                          .take(8)
                          .map(
                            (report) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: InkWell(
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        CivicReportDetailScreen(report: report),
                                  ),
                                ),
                                child: _ReportTile(
                                  report: report,
                                  showRecommendation: true,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
            ),
            const SizedBox(height: 18),
            _SectionCard(
              title: 'Critical Alerts',
              subtitle: 'High priority reports requiring immediate assignment',
              child: Column(
                children: reports
                    .where(
                      (r) =>
                          (r.aiPriority == 'critical' ||
                              r.aiPriority == 'high') &&
                          r.status == CivicReportStatus.reported,
                    )
                    .take(5)
                    .map(
                      (report) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: InkWell(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  CivicReportDetailScreen(report: report),
                            ),
                          ),
                          child: _ReportTile(
                            report: report,
                            showRecommendation: true,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        );
      },
    );
  }
}

class AdminAssignmentsTab extends StatelessWidget {
  const AdminAssignmentsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CivicReport>>(
      stream: CivicService.instance.allReports(),
      builder: (context, snapshot) {
        final reports = snapshot.data ?? [];
        final pendingReports = reports
            .where((r) => r.status == CivicReportStatus.reported)
            .toList();

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const _HeroPanel(
              title: 'Smart Assignment',
              subtitle:
                  'Route new complaints to available field drivers based on proximity and workload.',
            ),
            const SizedBox(height: 18),
            if (pendingReports.isEmpty)
              const _SectionCard(
                title: 'No pending tasks',
                subtitle: 'All reported issues have been assigned to drivers.',
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Icon(
                      Icons.check_circle_outline_rounded,
                      size: 48,
                      color: CivicColors.green,
                    ),
                  ),
                ),
              )
            else
              ...pendingReports.map(
                (report) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _AdminAssignmentTile(report: report),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AdminAssignmentTile extends StatelessWidget {
  const _AdminAssignmentTile({required this.report});

  final CivicReport report;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: report.category ?? 'Garbage report',
      subtitle:
          '${report.citizenName} â€¢ ${report.address ?? 'Location attached'}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StatusRow(report: report),
          const SizedBox(height: 10),
          _PhotoPreview(report: report),
          const SizedBox(height: 10),
          if ((report.description ?? '').isNotEmpty) Text(report.description!),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openMaps(report.location),
                  icon: const Icon(Icons.map_rounded),
                  label: const Text('Open map'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: report.status == CivicReportStatus.completed
                      ? null
                      : () => _showAssignSheet(context, report),
                  icon: const Icon(Icons.assignment_ind_rounded),
                  label: Text(
                    report.driverId == null ? 'Assign driver' : 'Reassign',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showAssignSheet(
    BuildContext context,
    CivicReport report,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 18,
            right: 18,
            top: 12,
            bottom: MediaQuery.of(context).padding.bottom + 18,
          ),
          child: StreamBuilder<List<CivicUser>>(
            stream: CivicService.instance.drivers(),
            builder: (context, snapshot) {
              final drivers = snapshot.data ?? [];
              if (drivers.isEmpty) {
                return const Text('No driver accounts available yet.');
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Assign driver',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Choose the driver who should handle this location.',
                  ),
                  const SizedBox(height: 16),
                  ...drivers.map(
                    (driver) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        tileColor: const Color(0xFFF5F8F6),
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFE4F1EA),
                          child: Icon(
                            Icons.local_shipping_rounded,
                            color: CivicColors.green,
                          ),
                        ),
                        title: Text(driver.name),
                        subtitle: Text(driver.email),
                        trailing: ElevatedButton(
                          onPressed: () async {
                            await CivicService.instance.assignDriver(
                              report: report,
                              driver: driver,
                            );
                            if (context.mounted) Navigator.pop(context);
                          },
                          child: const Text('Assign'),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class AdminMapTab extends StatefulWidget {
  const AdminMapTab({super.key});

  @override
  State<AdminMapTab> createState() => _AdminMapTabState();
}

class _AdminMapTabState extends State<AdminMapTab> {
  String? _statusFilter;
  String? _priorityFilter;
  double _zoom = 12;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CivicReport>>(
      stream: CivicService.instance.allReports(),
      builder: (context, snapshot) {
        var reports = snapshot.data ?? [];

        if (_statusFilter != null) {
          reports = reports.where((r) => r.status == _statusFilter).toList();
        }
        if (_priorityFilter != null) {
          reports = reports
              .where((r) => r.aiPriority == _priorityFilter)
              .toList();
        }

        final initial = reports.isNotEmpty
            ? reports.first.location
            : const LatLng(16.7050, 74.2433);

        // Simple clustering logic
        final markers = <Marker>{};
        final clusters = <LatLng, List<CivicReport>>{};
        const clusterRadius = 0.02; // Roughly proportional to distance

        if (_zoom > 15) {
          // No clustering at high zoom
          for (final r in reports) {
            markers.add(_createMarker(r));
          }
        } else {
          for (final r in reports) {
            LatLng? clusterCenter;
            for (final center in clusters.keys) {
              final dist =
                  (center.latitude - r.location.latitude).abs() +
                  (center.longitude - r.location.longitude).abs();
              if (dist < clusterRadius) {
                clusterCenter = center;
                break;
              }
            }

            if (clusterCenter != null) {
              clusters[clusterCenter]!.add(r);
            } else {
              clusters[r.location] = [r];
            }
          }

          for (final entry in clusters.entries) {
            if (entry.value.length == 1) {
              markers.add(_createMarker(entry.value.first));
            } else {
              markers.add(
                Marker(
                  markerId: MarkerId(
                    'cluster_${entry.key.latitude}_${entry.key.longitude}',
                  ),
                  position: entry.key,
                  icon: BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueViolet,
                  ),
                  infoWindow: InfoWindow(
                    title: '${entry.value.length} reports here',
                    snippet: 'Tap to see reports',
                  ),
                ),
              );
            }
          }
        }

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const _HeroPanel(
              title: 'Operational Heatmap',
              subtitle:
                  'Monitor issue density and field response visually across all city wards.',
            ),
            const SizedBox(height: 18),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    label: 'All Status',
                    isSelected: _statusFilter == null,
                    onSelected: (_) => setState(() => _statusFilter = null),
                  ),
                  const SizedBox(width: 8),
                  ...[
                    CivicReportStatus.reported,
                    CivicReportStatus.assigned,
                    CivicReportStatus.inProgress,
                    CivicReportStatus.completed,
                  ].map(
                    (s) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _FilterChip(
                        label: CivicReportStatus.label(s),
                        isSelected: _statusFilter == s,
                        onSelected: (selected) =>
                            setState(() => _statusFilter = selected ? s : null),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    label: 'All Priorities',
                    isSelected: _priorityFilter == null,
                    onSelected: (_) => setState(() => _priorityFilter = null),
                  ),
                  const SizedBox(width: 8),
                  ...['critical', 'high', 'medium'].map(
                    (p) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _FilterChip(
                        label: p.toUpperCase(),
                        isSelected: _priorityFilter == p,
                        onSelected: (selected) => setState(
                          () => _priorityFilter = selected ? p : null,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 400,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: initial,
                    zoom: _zoom,
                  ),
                  myLocationButtonEnabled: false,
                  onCameraMove: (pos) => _zoom = pos.zoom,
                  onCameraIdle: () => setState(() {}),
                  markers: markers,
                ),
              ),
            ),
            const SizedBox(height: 18),
            _SectionCard(
              title: 'Filtered Results (${reports.length})',
              subtitle: 'Tap marker or list item to view details',
              child: Column(
                children: reports
                    .take(10)
                    .map(
                      (report) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: InkWell(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  CivicReportDetailScreen(report: report),
                            ),
                          ),
                          child: _ReportTile(report: report),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        );
      },
    );
  }

  Marker _createMarker(CivicReport report) {
    return Marker(
      markerId: MarkerId(report.id),
      position: report.location,
      icon: BitmapDescriptor.defaultMarkerWithHue(
        _markerHue(report.status, report.aiPriority),
      ),
      infoWindow: InfoWindow(
        title: report.category ?? 'Report',
        snippet:
            '${CivicReportStatus.label(report.status)} â€¢ ${report.aiPriority.toUpperCase()}',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CivicReportDetailScreen(report: report),
          ),
        ),
      ),
    );
  }

  double _markerHue(String status, String priority) {
    if (status == CivicReportStatus.completed) return BitmapDescriptor.hueGreen;
    if (priority == 'critical') return BitmapDescriptor.hueRed;
    if (priority == 'high') return BitmapDescriptor.hueOrange;
    if (status == CivicReportStatus.inProgress) return BitmapDescriptor.hueCyan;
    if (status == CivicReportStatus.assigned) return BitmapDescriptor.hueAzure;
    return BitmapDescriptor.hueYellow;
  }
}

class DriversDirectoryTab extends StatelessWidget {
  const DriversDirectoryTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CivicUser>>(
      stream: CivicService.instance.drivers(),
      builder: (context, snapshot) {
        final drivers = snapshot.data ?? [];
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const _HeroPanel(
              title: 'Driver operations',
              subtitle:
                  'Manage available cleanup drivers and ensure enough field capacity for active wards.',
            ),
            const SizedBox(height: 18),
            ...drivers.map(
              (driver) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _SectionCard(
                  title: driver.name,
                  subtitle: driver.email,
                  child: Row(
                    children: [
                      const Icon(
                        Icons.phone_android_rounded,
                        color: CivicColors.teal,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          driver.phone.isEmpty
                              ? 'Phone not added'
                              : driver.phone,
                        ),
                      ),
                      _Pill(
                        label: driver.isActive ? 'Active' : 'Inactive',
                        color: driver.isActive
                            ? CivicColors.green
                            : CivicColors.muted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (drivers.isEmpty)
              const _SectionCard(
                title: 'No drivers yet',
                subtitle:
                    'Create driver accounts from the login/register screen for demo and testing.',
                child: SizedBox.shrink(),
              ),
          ],
        );
      },
    );
  }
}

class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  int _index = 0;
  LatLng? _me;

  @override
  void initState() {
    super.initState();
    _loadMe();
  }

  Future<void> _loadMe() async {
    try {
      final position = await CivicService.instance.captureCurrentLocation();
      if (mounted) setState(() => _me = position);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DriverTasksTab(myLocation: _me),
      DriverRouteTab(myLocation: _me),
      const DriverAttendanceTab(),
      const NotificationsTab(title: 'Driver Updates'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Driver Console'),
        actions: [
          IconButton(
            onPressed: CivicService.instance.signOut,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            selectedIcon: Icon(Icons.list_alt),
            label: 'Tasks',
          ),
          NavigationDestination(
            icon: Icon(Icons.route_outlined),
            selectedIcon: Icon(Icons.route),
            label: 'Route',
          ),
          NavigationDestination(
            icon: Icon(Icons.how_to_reg_outlined),
            selectedIcon: Icon(Icons.how_to_reg),
            label: 'Attendance',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_outlined),
            selectedIcon: Icon(Icons.notifications),
            label: 'Updates',
          ),
        ],
      ),
    );
  }
}

class DriverAttendanceTab extends StatelessWidget {
  const DriverAttendanceTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: CivicService.instance.attendanceHistory(),
      builder: (context, snapshot) {
        final history = snapshot.data ?? [];
        final activeSession =
            history.isNotEmpty && history.first['status'] == 'active'
            ? history.first
            : null;

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const _HeroPanel(
              title: 'Attendance tracking',
              subtitle:
                  'Check-in at start of shift and check-out when operations are complete.',
            ),
            const SizedBox(height: 18),
            _SectionCard(
              title: activeSession != null
                  ? 'Shift in progress'
                  : 'Ready to work',
              subtitle: activeSession != null
                  ? 'Started at ${activeSession['checkInAt']?.toDate().toString().split('.')[0]}'
                  : 'Please check-in to begin your daily tasks.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (activeSession != null) ...[
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Icon(
                          Icons.timer_outlined,
                          size: 64,
                          color: CivicColors.green,
                        ),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () =>
                          CivicService.instance.checkOut(activeSession['id']),
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Check Out'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: CivicColors.red,
                      ),
                    ),
                  ] else ...[
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Icon(
                          Icons.how_to_reg_rounded,
                          size: 64,
                          color: CivicColors.muted,
                        ),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => CivicService.instance.checkIn(),
                      icon: const Icon(Icons.login_rounded),
                      label: const Text('Check In'),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            _SectionCard(
              title: 'Shift History',
              subtitle: 'Your recent check-in/out records',
              child: history.isEmpty
                  ? const Text('No history found.')
                  : Column(
                      children: history.map((record) {
                        final checkIn = record['checkInAt']?.toDate();
                        final checkOut = record['checkOutAt']?.toDate();
                        String duration = 'â€”';
                        if (checkIn != null && checkOut != null) {
                          final diff = checkOut.difference(checkIn);
                          duration = '${diff.inHours}h ${diff.inMinutes % 60}m';
                        }

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            backgroundColor: record['status'] == 'active'
                                ? CivicColors.green.withValues(alpha: 0.1)
                                : Colors.grey[100],
                            child: Icon(
                              record['status'] == 'active'
                                  ? Icons.play_arrow_rounded
                                  : Icons.check_rounded,
                              color: record['status'] == 'active'
                                  ? CivicColors.green
                                  : Colors.grey,
                            ),
                          ),
                          title: Text(
                            checkIn != null
                                ? checkIn.toString().split('.')[0]
                                : 'Unknown',
                          ),
                          subtitle: Text(
                            record['status'] == 'active'
                                ? 'Shift active'
                                : 'Completed: $duration',
                          ),
                        );
                      }).toList(),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class DriverTasksTab extends StatefulWidget {
  const DriverTasksTab({super.key, required this.myLocation});

  final LatLng? myLocation;

  @override
  State<DriverTasksTab> createState() => _DriverTasksTabState();
}

class _DriverTasksTabState extends State<DriverTasksTab> {
  bool _isOffline = false;

  @override
  void initState() {
    super.initState();
    _checkConnectivity();
  }

  void _checkConnectivity() {
    Connectivity().onConnectivityChanged.listen((results) {
      if (mounted) {
        setState(() {
          _isOffline =
              results.isEmpty || results.contains(ConnectivityResult.none);
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CivicReport>>(
      stream: CivicService.instance.driverReports(),
      builder: (context, snapshot) {
        var reports = snapshot.data ?? [];

        // If offline and no reports from stream, try loading from cache
        if (_isOffline && reports.isEmpty) {
          final box = Hive.box('task_cache');
          final cached = box.get('driver_reports');
          if (cached != null) {
            reports = List<CivicReport>.from(cached);
          }
        }

        final sortedReports = _optimizedTaskOrder(
          reports
              .where((report) => report.status != CivicReportStatus.completed)
              .toList(),
          widget.myLocation,
        );

        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);

        final assignedToday = reports
            .where(
              (r) =>
                  (r.status == CivicReportStatus.assigned ||
                      r.status == CivicReportStatus.inProgress ||
                      r.status == CivicReportStatus.completed) &&
                  r.updatedAt != null &&
                  r.updatedAt!.isAfter(today),
            )
            .length;

        final completedTodayReports = reports
            .where(
              (r) =>
                  r.status == CivicReportStatus.completed &&
                  r.completedAt != null &&
                  r.completedAt!.isAfter(today),
            )
            .toList();

        final completedToday = completedTodayReports.length;

        String avgDuration = 'â€”';
        if (completedToday > 0) {
          final totalMinutes = completedTodayReports.fold<int>(0, (sum, r) {
            if (r.updatedAt == null || r.completedAt == null) return sum;
            return sum + r.completedAt!.difference(r.updatedAt!).inMinutes;
          });
          final avgMinutes = totalMinutes ~/ completedToday;
          avgDuration = '${avgMinutes}m';
        }

        return Column(
          children: [
            if (_isOffline)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8),
                color: CivicColors.amber,
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.wifi_off_rounded, size: 16, color: Colors.white),
                    SizedBox(width: 8),
                    Text(
                      'Working Offline - Data may be outdated',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  const _HeroPanel(
                    title: 'Field Operations',
                    subtitle:
                        'Manage your assigned cleanup tasks and report completion with photo evidence.',
                  ),
                  const SizedBox(height: 18),
                  _SectionCard(
                    title: 'Workload Summary',
                    subtitle: 'Your performance for the current shift',
                    child: Row(
                      children: [
                        Expanded(
                          child: _MetricCard(
                            label: 'Assigned Today',
                            value: '$assignedToday',
                            color: CivicColors.amber,
                            icon: Icons.assignment_rounded,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _MetricCard(
                            label: 'Done Today',
                            value: '$completedToday',
                            color: CivicColors.green,
                            icon: Icons.check_circle_rounded,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _MetricCard(
                            label: 'Avg Duration',
                            value: avgDuration,
                            color: CivicColors.teal,
                            icon: Icons.timer_outlined,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _SectionCard(
                    title: 'Task Queue',
                    subtitle: widget.myLocation == null
                        ? 'Allow location for shortest-route ordering.'
                        : 'Ordered by shortest nearest-next route.',
                    child: sortedReports.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text('No assigned tasks.'),
                            ),
                          )
                        : Column(
                            children: sortedReports
                                .map(
                                  (report) => Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: InkWell(
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              DriverTaskDetailScreen(
                                                report: report,
                                              ),
                                        ),
                                      ),
                                      child: _DriverTaskTile(report: report),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DriverTaskTile extends StatelessWidget {
  const _DriverTaskTile({required this.report});

  final CivicReport report;

  @override
  Widget build(BuildContext context) {
    final priorityColor = switch (report.aiPriority) {
      'critical' => CivicColors.red,
      'high' => CivicColors.amber,
      _ => CivicColors.muted,
    };

    return _SectionCard(
      title: report.category ?? 'Garbage cleanup',
      subtitle: report.address ?? 'Location attached',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _StatusRow(report: report),
              _Pill(
                label: report.aiPriority.toUpperCase(),
                color: priorityColor,
              ),
            ],
          ),
          const SizedBox(height: 10),
          _PhotoPreview(report: report),
          const SizedBox(height: 10),
          Text(
            report.description?.isEmpty ?? true
                ? 'No extra description provided.'
                : report.description!,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openMaps(report.location),
                  icon: const Icon(Icons.navigation_rounded),
                  label: const Text('Navigate'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: report.status == CivicReportStatus.completed
                      ? null
                      : () async {
                          if (report.status == CivicReportStatus.reported ||
                              report.status == CivicReportStatus.assigned) {
                            await CivicService.instance.startDriverTask(report);
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    DriverTaskDetailScreen(report: report),
                              ),
                            );
                          }
                        },
                  icon: Icon(
                    report.status == CivicReportStatus.inProgress
                        ? Icons.task_alt_rounded
                        : Icons.play_arrow_rounded,
                  ),
                  label: Text(
                    report.status == CivicReportStatus.inProgress
                        ? 'Complete'
                        : 'Start',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class DriverRouteTab extends StatelessWidget {
  const DriverRouteTab({super.key, required this.myLocation});

  final LatLng? myLocation;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CivicReport>>(
      stream: CivicService.instance.driverReports(),
      builder: (context, snapshot) {
        final reports = _optimizedTaskOrder(
          (snapshot.data ?? [])
              .where((report) => report.status != CivicReportStatus.completed)
              .toList(),
          myLocation,
        );
        final initial =
            myLocation ??
            (reports.isNotEmpty
                ? reports.first.location
                : const LatLng(16.7050, 74.2433));
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const _HeroPanel(
              title: 'Route and field map',
              subtitle:
                  'Stops are ordered as a shortest nearest-next route from your current location.',
            ),
            const SizedBox(height: 18),
            if (reports.isNotEmpty) ...[
              ElevatedButton.icon(
                onPressed: () =>
                    _openRouteDirections(origin: myLocation, stops: reports),
                icon: const Icon(Icons.directions_rounded),
                label: Text(
                  'Open driving directions (${reports.length} stops)',
                ),
              ),
              const SizedBox(height: 18),
            ],
            SizedBox(
              height: 340,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: initial,
                    zoom: 12,
                  ),
                  myLocationEnabled: myLocation != null,
                  markers: {
                    if (myLocation != null)
                      Marker(
                        markerId: const MarkerId('me'),
                        position: myLocation!,
                        infoWindow: const InfoWindow(title: 'Your location'),
                        icon: BitmapDescriptor.defaultMarkerWithHue(
                          BitmapDescriptor.hueAzure,
                        ),
                      ),
                    for (final report in reports)
                      Marker(
                        markerId: MarkerId(report.id),
                        position: report.location,
                        infoWindow: InfoWindow(
                          title:
                              '${reports.indexOf(report) + 1}. ${report.category ?? 'Task'}',
                          snippet: report.address,
                        ),
                      ),
                  },
                ),
              ),
            ),
            const SizedBox(height: 18),
            ...reports.asMap().entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  tileColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: CivicColors.green.withValues(alpha: 0.1),
                    child: Text(
                      '${entry.key + 1}',
                      style: const TextStyle(
                        color: CivicColors.green,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  title: Text(entry.value.category ?? 'Cleanup Task'),
                  subtitle: Text(
                    entry.value.address ??
                        'Pin: ${entry.value.location.latitude.toStringAsFixed(5)}, ${entry.value.location.longitude.toStringAsFixed(5)}',
                  ),
                  trailing: IconButton(
                    tooltip: 'Navigate',
                    icon: const Icon(
                      Icons.navigation_rounded,
                      color: CivicColors.green,
                    ),
                    onPressed: () => _openMaps(entry.value.location),
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          DriverTaskDetailScreen(report: entry.value),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class DriverTaskDetailScreen extends StatefulWidget {
  final CivicReport report;

  const DriverTaskDetailScreen({super.key, required this.report});

  @override
  State<DriverTaskDetailScreen> createState() => _DriverTaskDetailScreenState();
}

class _DriverTaskDetailScreenState extends State<DriverTaskDetailScreen> {
  final _picker = ImagePicker();
  String? _proofPath;
  bool _busy = false;

  Future<void> _takeProof() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 70,
    );
    if (file != null) {
      setState(() => _proofPath = file.path);
    }
  }

  Future<void> _updateStatus(String status) async {
    setState(() => _busy = true);
    try {
      if (status == 'start') {
        await CivicService.instance.startDriverTask(widget.report);
      } else {
        if (_proofPath == null)
          throw Exception('Completion proof is required.');
        await CivicService.instance.completeDriverTask(
          widget.report,
          proofPath: _proofPath,
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isInProgress = widget.report.status == CivicReportStatus.inProgress;
    final isCompleted = widget.report.status == CivicReportStatus.completed;

    return Scaffold(
      appBar: AppBar(title: const Text('Task Details')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _SectionCard(
            title: widget.report.category ?? 'Garbage cleanup',
            subtitle: widget.report.address ?? 'Location attached',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StatusRow(report: widget.report),
                const SizedBox(height: 16),
                _PhotoPreview(report: widget.report),
                const SizedBox(height: 16),
                const Text(
                  'Issue Description',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(widget.report.description ?? 'No extra details.'),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (!isCompleted)
            _SectionCard(
              title: 'Action required',
              subtitle: isInProgress
                  ? 'Take a photo of the cleaned site to finish'
                  : 'Start the task when you arrive at the site',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isInProgress) ...[
                    if (_proofPath == null)
                      OutlinedButton.icon(
                        onPressed: _takeProof,
                        icon: const Icon(Icons.camera_alt_rounded),
                        label: const Text('Capture Proof Photo'),
                      )
                    else
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          File(_proofPath!),
                          height: 200,
                          fit: BoxFit.cover,
                        ),
                      ),
                    const SizedBox(height: 16),
                  ],
                  ElevatedButton(
                    onPressed: _busy
                        ? null
                        : () => _updateStatus(
                            isInProgress ? 'complete' : 'start',
                          ),
                    child: Text(
                      _busy
                          ? 'Processing...'
                          : (isInProgress ? 'Mark as Completed' : 'Start Task'),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class NotificationsTab extends StatelessWidget {
  const NotificationsTab({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CivicNotification>>(
      stream: CivicService.instance.notifications(),
      builder: (context, snapshot) {
        final items = snapshot.data ?? [];
        final unreadCount = items.where((i) => !i.read).length;

        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final todayItems = items
            .where((i) => i.createdAt.isAfter(today))
            .toList();
        final earlierItems = items
            .where((i) => i.createdAt.isBefore(today))
            .toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Expanded(
                    child: _HeroPanel(
                      title: title,
                      subtitle: 'Status changes and assignments arrive here.',
                      trailing: unreadCount > 0
                          ? Badge.count(count: unreadCount)
                          : null,
                    ),
                  ),
                ],
              ),
            ),
            if (items.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () =>
                          CivicService.instance.markAllNotificationsRead(),
                      icon: const Icon(Icons.done_all_rounded),
                      label: const Text('Mark all as read'),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: items.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.notifications_none_rounded,
                            size: 64,
                            color: CivicColors.muted,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'You\'re all caught up',
                            style: TextStyle(color: CivicColors.muted),
                          ),
                        ],
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      children: [
                        if (todayItems.isNotEmpty) ...[
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              'Today',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: CivicColors.muted,
                              ),
                            ),
                          ),
                          ...todayItems.map(
                            (item) => _NotificationTile(item: item),
                          ),
                        ],
                        if (earlierItems.isNotEmpty) ...[
                          const Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: 16,
                              horizontal: 0,
                            ),
                            child: Text(
                              'Earlier',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: CivicColors.muted,
                              ),
                            ),
                          ),
                          ...earlierItems.map(
                            (item) => _NotificationTile(item: item),
                          ),
                        ],
                        const SizedBox(height: 24),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final CivicNotification item;

  const _NotificationTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: () async {
          await CivicService.instance.markNotificationRead(item.id);
          if (item.reportId != null && context.mounted) {
            final report = await CivicService.instance.getReport(
              item.reportId!,
            );
            if (report != null && context.mounted) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CivicReportDetailScreen(report: report),
                ),
              );
            }
          }
        },
        tileColor: item.read
            ? Colors.white
            : CivicColors.green.withValues(alpha: 0.05),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: item.read
              ? BorderSide.none
              : BorderSide(color: CivicColors.green.withValues(alpha: 0.1)),
        ),
        leading: CircleAvatar(
          backgroundColor: _getIconColor(item.title).withValues(alpha: 0.1),
          child: Icon(_getIcon(item.title), color: _getIconColor(item.title)),
        ),
        title: Text(
          item.title,
          style: TextStyle(
            fontWeight: item.read ? FontWeight.normal : FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.body),
            const SizedBox(height: 4),
            Text(
              _timeAgo(item.createdAt),
              style: const TextStyle(fontSize: 11, color: CivicColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getIcon(String title) {
    final t = title.toLowerCase();
    if (t.contains('assigned')) return Icons.local_shipping_rounded;
    if (t.contains('started')) return Icons.play_circle_outline_rounded;
    if (t.contains('cleaned') || t.contains('completed'))
      return Icons.verified_rounded;
    if (t.contains('report submitted'))
      return Icons.check_circle_outline_rounded;
    return Icons.notifications_rounded;
  }

  Color _getIconColor(String title) {
    final t = title.toLowerCase();
    if (t.contains('assigned')) return CivicColors.blue;
    if (t.contains('started')) return CivicColors.teal;
    if (t.contains('cleaned') || t.contains('completed'))
      return CivicColors.green;
    return CivicColors.green;
  }

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.report});

  final CivicReport report;

  @override
  Widget build(BuildContext context) {
    final color = switch (report.status) {
      CivicReportStatus.reported => CivicColors.amber,
      CivicReportStatus.assigned => CivicColors.blue,
      CivicReportStatus.inProgress => CivicColors.teal,
      CivicReportStatus.completed => CivicColors.green,
      _ => CivicColors.muted,
    };

    return Row(
      children: [
        _Pill(label: CivicReportStatus.label(report.status), color: color),
        const SizedBox(width: 8),
        _Pill(label: report.aiPriority.toUpperCase(), color: CivicColors.muted),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _PhotoPreview extends StatelessWidget {
  const _PhotoPreview({required this.report});

  final CivicReport report;

  @override
  Widget build(BuildContext context) {
    final widget = report.photoUrl != null && report.photoUrl!.isNotEmpty
        ? CachedNetworkImage(
            imageUrl: report.photoUrl!,
            fit: BoxFit.cover,
            placeholder: (context, url) =>
                const ShimmerPlaceholder(width: double.infinity, height: 180),
            errorWidget: (context, url, error) => _emptyPhoto(),
          )
        : report.localPhotoPath != null && report.localPhotoPath!.isNotEmpty
        ? Image.file(
            File(report.localPhotoPath!),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _emptyPhoto(),
          )
        : _emptyPhoto();

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(height: 180, width: double.infinity, child: widget),
    );
  }

  Widget _emptyPhoto() {
    return Container(
      color: const Color(0xFFEAF0EC),
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_not_supported_outlined,
        color: CivicColors.muted,
        size: 42,
      ),
    );
  }
}

class _ReportTile extends StatelessWidget {
  const _ReportTile({required this.report, this.showRecommendation = false});

  final CivicReport report;
  final bool showRecommendation;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                report.category ?? 'Garbage report',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              _Pill(
                label: CivicReportStatus.label(report.status),
                color: _statusColor(report.status),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            report.address ?? 'No address attached',
            style: const TextStyle(color: CivicColors.muted, fontSize: 12),
          ),
          if (showRecommendation && report.aiRecommendation.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F7F2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.auto_awesome,
                    size: 14,
                    color: CivicColors.green,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      report.aiRecommendation,
                      style: const TextStyle(
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                report.createdAt.toString().split(' ')[0],
                style: const TextStyle(fontSize: 11, color: CivicColors.muted),
              ),
              Text(
                'Priority: ${report.aiPriority.toUpperCase()}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: _priorityColor(report.aiPriority),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    return switch (status) {
      CivicReportStatus.reported => CivicColors.amber,
      CivicReportStatus.assigned => CivicColors.blue,
      CivicReportStatus.inProgress => CivicColors.teal,
      CivicReportStatus.completed => CivicColors.green,
      _ => CivicColors.muted,
    };
  }

  Color _priorityColor(String p) {
    return switch (p) {
      'critical' => CivicColors.red,
      'high' => CivicColors.amber,
      _ => CivicColors.muted,
    };
  }
}

class _WardScoreCard extends StatelessWidget {
  const _WardScoreCard();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CivicReport>>(
      stream: CivicService.instance.allReports(),
      builder: (context, snapshot) {
        final reports = snapshot.data ?? [];
        final completed = reports
            .where((report) => report.status == CivicReportStatus.completed)
            .length;
        final score = reports.isEmpty
            ? 0
            : ((completed / reports.length) * 100).round().clamp(0, 100);
        final color = score >= 75
            ? CivicColors.green
            : (score >= 40 ? CivicColors.amber : CivicColors.red);

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: color.withValues(alpha: 0.3),
                      width: 2,
                    ),
                  ),
                  child: Text(
                    '$score',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ward Cleanliness Score',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        'Based on live resolution rate in your area.',
                        style: TextStyle(
                          color: CivicColors.muted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.info_outline_rounded,
                  color: CivicColors.muted,
                  size: 20,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

Future<void> _openMaps(LatLng loc) async {
  final url =
      'https://www.google.com/maps/dir/?api=1&travelmode=driving&destination=${_latLngParam(loc)}';
  final uri = Uri.parse(url);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

Future<void> _openRouteDirections({
  required LatLng? origin,
  required List<CivicReport> stops,
}) async {
  if (stops.isEmpty) return;

  final orderedStops = _optimizedTaskOrder(stops, origin);
  final destination = orderedStops.last.location;
  final waypointStops = orderedStops.take(orderedStops.length - 1).toList();

  final params = <String, String>{
    'api': '1',
    'travelmode': 'driving',
    'destination': _latLngParam(destination),
    if (origin != null) 'origin': _latLngParam(origin),
    if (waypointStops.isNotEmpty)
      'waypoints': waypointStops
          .map((report) => _latLngParam(report.location))
          .join('|'),
  };

  final uri = Uri.https('www.google.com', '/maps/dir/', params);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

List<CivicReport> _optimizedTaskOrder(
  List<CivicReport> reports,
  LatLng? start,
) {
  final remaining = List<CivicReport>.from(reports);
  if (remaining.length <= 1) return remaining;

  final ordered = <CivicReport>[];
  LatLng current = start ?? remaining.first.location;
  if (start == null) {
    ordered.add(remaining.removeAt(0));
    current = ordered.first.location;
  }

  while (remaining.isNotEmpty) {
    remaining.sort(
      (a, b) => _distanceKm(
        current,
        a.location,
      ).compareTo(_distanceKm(current, b.location)),
    );
    final next = remaining.removeAt(0);
    ordered.add(next);
    current = next.location;
  }

  return ordered;
}

double _distanceKm(LatLng from, LatLng to) {
  const radiusKm = 6371.0;
  final dLat = _degToRad(to.latitude - from.latitude);
  final dLng = _degToRad(to.longitude - from.longitude);
  final lat1 = _degToRad(from.latitude);
  final lat2 = _degToRad(to.latitude);
  final a =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1) * math.cos(lat2) * math.sin(dLng / 2) * math.sin(dLng / 2);
  return radiusKm * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

double _degToRad(double degrees) => degrees * math.pi / 180.0;

String _latLngParam(LatLng loc) => '${loc.latitude},${loc.longitude}';
