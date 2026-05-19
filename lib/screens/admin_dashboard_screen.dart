import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_colors.dart';
import '../config/app_sizes.dart';
import '../config/dimens.dart';
import '../models/report_model.dart';
import '../models/user_model.dart';
import '../models/shift_model.dart';
import '../services/firebase_service.dart';
import '../widgets/rounded_card.dart';
import 'login_screen.dart';

class _MapItem {
  const _MapItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.location,
    required this.isReport,
  });
  final String id;
  final String title;
  final String subtitle;
  final String status;
  final LatLng location;
  final bool isReport;
}

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  static const routeName = '/admin-dashboard';

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 6,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(
            'Municipal Admin',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
          ),
          elevation: 0,
          backgroundColor: Colors.white,
          actions: [
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout_rounded, color: AppColors.textSecondary),
              onPressed: () async {
                FirebaseService.instance.clearCachedRole();
                await FirebaseAuth.instance.signOut();
                if (!mounted) return;
                Navigator.of(context).pushNamedAndRemoveUntil(
                  LoginScreen.routeName,
                  (route) => false,
                );
              },
            ),
            const SizedBox(width: 8),
          ],
          bottom: TabBar(
            isScrollable: true,
            indicatorColor: AppColors.primaryGreen,
            indicatorWeight: 3,
            labelColor: AppColors.primaryGreen,
            unselectedLabelColor: AppColors.textMuted,
            labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            tabs: const [
              Tab(text: 'USERS'),
              Tab(text: 'REPORTS'),
              Tab(text: 'SPECIAL'),
              Tab(text: 'DRIVERS'),
              Tab(text: 'SHIFTS'),
              Tab(text: 'LIVE MAP'),
            ],
          ),
        ),
        body: SafeArea(
          child: TabBarView(
            children: [
              _UserManagementSection(),
              _GarbageRequestsSection(),
              _SpecialRequestsSection(),
              _DriversSection(),
              _ShiftMonitoringSection(),
              _AdminMapSection(),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserManagementSection extends StatefulWidget {
  const _UserManagementSection();

  @override
  State<_UserManagementSection> createState() => _UserManagementSectionState();
}

class _UserManagementSectionState extends State<_UserManagementSection> {
  final _searchController = TextEditingController();
  String? _roleFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search name or email',
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ElevatedButton.icon(
                onPressed: () => _showCreateDriverDialog(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Driver'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Row(
            children: [
              const Text('Filter:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('All'),
                selected: _roleFilter == null,
                onSelected: (_) => setState(() => _roleFilter = null),
              ),
              const SizedBox(width: 8),
              for (final role in ['citizen', 'admin', 'driver'])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(role[0].toUpperCase() + role.substring(1)),
                    selected: _roleFilter == role,
                    onSelected: (val) => setState(() => _roleFilter = val ? role : null),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<AppUser>>(
            stream: FirebaseService.instance.usersStream(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red, size: 48),
                      const SizedBox(height: 16),
                      Text('Error: ${snapshot.error}', textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => setState(() {}),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final all = snapshot.data ?? [];
              final query = _searchController.text.trim().toLowerCase();
              
              var users = all;
              if (query.isNotEmpty) {
                users = users.where((u) =>
                    u.name.toLowerCase().contains(query) ||
                    u.email.toLowerCase().contains(query)).toList();
              }
              if (_roleFilter != null) {
                users = users.where((u) => u.role == _roleFilter).toList();
              }

              if (users.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.people_outline, size: 64, color: Colors.grey.withOpacity(0.5)),
                      const SizedBox(height: 16),
                      Text(
                        all.isEmpty ? 'No users found in database.' : 'No users match your filters.',
                        style: const TextStyle(color: Colors.grey, fontSize: 16),
                      ),
                    ],
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.only(bottom: 80),
                itemCount: users.length,
                separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final user = users[index];
                  return RoundedCard(
                    title: user.name,
                    icon: user.role == 'admin' 
                        ? Icons.admin_panel_settings 
                        : (user.role == 'driver' ? Icons.local_shipping : Icons.person),
                    subtitle:
                        '${user.email}\nRole: ${user.role} • Active: ${user.isActive ? 'Yes' : 'No'}',
                    onTap: () => _showUserActionsBottomSheet(context, user),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _showUserActionsBottomSheet(BuildContext context, AppUser user) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        String selectedRole = user.role;
        bool isActive = user.isActive;

        return Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            top: AppSpacing.lg,
            bottom: MediaQuery.of(context).padding.bottom + AppSpacing.lg,
          ),
          child: StatefulBuilder(
            builder: (context, setState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    user.email,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const Text('Role'),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: [
                      for (final role in ['citizen', 'admin', 'driver'])
                        ChoiceChip(
                          label: Text(role),
                          selected: selectedRole == role,
                          onSelected: (selected) {
                            if (!selected) return;
                            setState(() => selectedRole = role);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      const Text('Active'),
                      const SizedBox(width: AppSpacing.sm),
                      Switch(
                        value: isActive,
                        onChanged: (value) => setState(() => isActive = value),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            await FirebaseService.instance.updateUserRole(
                              userId: user.id,
                              role: selectedRole,
                            );
                            await FirebaseFirestore.instance
                                .collection('users')
                                .doc(user.id)
                                .set(
                              {
                                'isActive': isActive,
                                'updatedAt': FieldValue.serverTimestamp(),
                              },
                              SetOptions(merge: true),
                            );
                            if (context.mounted) Navigator.pop(context);
                          },
                          child: const Text('Save'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      IconButton(
                        tooltip: 'Delete user',
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () async {
                          final confirmed = await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Delete user?'),
                                  content: const Text(
                                    'This will remove the user document from Firestore. '
                                    'Auth credentials will remain until removed from Firebase Auth.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.of(context).pop(false),
                                      child: const Text('Cancel'),
                                    ),
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.of(context).pop(true),
                                      child: const Text('Delete'),
                                    ),
                                  ],
                                ),
                              ) ??
                              false;
                          if (!confirmed) return;
                          await FirebaseFirestore.instance
                              .collection('users')
                              .doc(user.id)
                              .delete();
                          if (context.mounted) Navigator.pop(context);
                        },
                      )
                    ],
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _showCreateDriverDialog(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final phoneController = TextEditingController();
    final passwordController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Create Driver Account'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Full Name'),
                    validator: (value) =>
                        value == null || value.isEmpty ? 'Required' : null,
                  ),
                  TextFormField(
                    controller: emailController,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (value) =>
                        value == null || !value.contains('@') ? 'Invalid email' : null,
                  ),
                  TextFormField(
                    controller: phoneController,
                    decoration: const InputDecoration(labelText: 'Phone'),
                    validator: (value) =>
                        value == null || value.isEmpty ? 'Required' : null,
                  ),
                  TextFormField(
                    controller: passwordController,
                    decoration: const InputDecoration(labelText: 'Password'),
                    obscureText: true,
                    validator: (value) =>
                        value != null && value.length >= 6 ? null : 'Min 6 characters',
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                try {
                  await FirebaseService.instance.createUserWithRole(
                    email: emailController.text.trim(),
                    password: passwordController.text.trim(),
                    displayName: nameController.text.trim(),
                    phone: phoneController.text.trim(),
                    role: 'driver',
                  );
                  if (!context.mounted) return;
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Driver account created. Share the email and password with the driver to sign in.'),
                      duration: Duration(seconds: 4),
                    ),
                  );
                } catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to create driver: $e'),
                      duration: const Duration(seconds: 4),
                    ),
                  );
                }
              },
              child: const Text('Create'),
            ),
          ],
        );
      },
    );

    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
  }
}

class _GarbageRequestsSection extends StatefulWidget {
  const _GarbageRequestsSection();

  @override
  State<_GarbageRequestsSection> createState() => _GarbageRequestsSectionState();
}

class _GarbageRequestsSectionState extends State<_GarbageRequestsSection> {
  String? _statusFilter;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            ChoiceChip(
              label: const Text('All'),
              selected: _statusFilter == null,
              onSelected: (_) => setState(() => _statusFilter = null),
            ),
            for (final status in [ReportStatus.pending, ReportStatus.inProgress, ReportStatus.resolved])
              ChoiceChip(
                label: Text(status),
                selected: _statusFilter == status,
                onSelected: (_) => setState(() => _statusFilter = status),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Expanded(
          child: StreamBuilder<List<GarbageReportModel>>(
            stream: FirebaseService.instance.allReportsStream(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Error loading reports: ${snapshot.error}'));
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final all = snapshot.data ?? [];
              final reports = _statusFilter == null
                  ? all
                  : all.where((r) => r.status == _statusFilter).toList();
              if (reports.isEmpty) {
                return Center(
                  child: Text(
                    _statusFilter == null
                        ? 'No garbage reports yet.'
                        : 'No reports with status "$_statusFilter".',
                  ),
                );
              }
              return ListView.separated(
                itemCount: reports.length,
                separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final report = reports[index];
                  return RoundedCard(
                    title: report.category ?? 'Garbage Report',
                    icon: Icons.delete_sweep_outlined,
                    subtitle:
                        'Status: ${report.status}\nUser: ${report.userId}\nDriver: ${report.assignedDriverId ?? 'Unassigned'}',
                    onTap: () =>
                        _showAssignDriverBottomSheet(context, report: report),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _showAssignDriverBottomSheet(
    BuildContext context, {
    required GarbageReportModel report,
  }) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        String? selectedDriverId = report.assignedDriverId;
        String status = report.status ?? ReportStatus.pending;

        return Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            top: AppSpacing.lg,
            bottom: MediaQuery.of(context).padding.bottom + AppSpacing.lg,
          ),
          child: StatefulBuilder(
            builder: (context, setState) {
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.category ?? 'Garbage Report',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (report.description != null && report.description!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Text(
                          report.description!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    if (report.imagePath != null && report.imagePath!.startsWith('http'))
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: Image.network(
                            report.imagePath!,
                            height: 160,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    if (report.location != null) ...[
                      Text(
                        'Location: ${report.location!.latitude.toStringAsFixed(4)}, ${report.location!.longitude.toStringAsFixed(4)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textMuted,
                            ),
                      ),
                      TextButton.icon(
                        onPressed: () => launchUrl(
                          Uri.parse('https://www.google.com/maps?q=${report.location!.latitude},${report.location!.longitude}'),
                          mode: LaunchMode.externalApplication,
                        ),
                        icon: const Icon(Icons.map, size: 18),
                        label: const Text('Open in Maps'),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    const Text('Assign driver'),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    height: 120,
                    child: StreamBuilder<List<AppUser>>(
                      stream: FirebaseService.instance.driversStream(),
                      builder: (context, snapshot) {
                        final drivers = snapshot.data ?? [];
                        if (drivers.isEmpty) {
                          return const Center(
                            child: Text('No drivers available'),
                          );
                        }
                        return ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: drivers.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: AppSpacing.sm),
                          itemBuilder: (context, index) {
                            final driver = drivers[index];
                            final selected = selectedDriverId == driver.id;
                            return ChoiceChip(
                              label: Text(driver.name),
                              selected: selected,
                              onSelected: (value) {
                                if (!value) return;
                                setState(() => selectedDriverId = driver.id);
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const Text('Status'),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: [
                      for (final value in [
                        ReportStatus.pending,
                        ReportStatus.inProgress,
                        ReportStatus.resolved,
                      ])
                        ChoiceChip(
                          label: Text(value),
                          selected: status == value,
                          onSelected: (selected) {
                            if (!selected) return;
                            setState(() => status = value);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ElevatedButton(
                    onPressed: () async {
                      if (selectedDriverId != null) {
                        await FirebaseService.instance.assignDriverToReport(
                          reportId: report.id,
                          driverId: selectedDriverId!,
                        );
                      }
                      await FirebaseService.instance.updateReportStatus(
                        reportId: report.id,
                        status: status,
                      );
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: const Text('Save'),
                  ),
                ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _SpecialRequestsSection extends StatefulWidget {
  const _SpecialRequestsSection();

  @override
  State<_SpecialRequestsSection> createState() => _SpecialRequestsSectionState();
}

class _SpecialRequestsSectionState extends State<_SpecialRequestsSection> {
  String? _statusFilter;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            ChoiceChip(
              label: const Text('All'),
              selected: _statusFilter == null,
              onSelected: (_) => setState(() => _statusFilter = null),
            ),
            for (final status in [ReportStatus.pending, ReportStatus.inProgress, ReportStatus.resolved])
              ChoiceChip(
                label: Text(status),
                selected: _statusFilter == status,
                onSelected: (_) => setState(() => _statusFilter = status),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Expanded(
          child: StreamBuilder<List<SpecialRequestModel>>(
            stream: FirebaseService.instance.allSpecialRequestsStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final all = snapshot.data ?? [];
              final requests = _statusFilter == null
                  ? all
                  : all.where((r) => r.status == _statusFilter).toList();
              if (requests.isEmpty) {
                return Center(
                  child: Text(
                    _statusFilter == null
                        ? 'No special pickup requests yet.'
                        : 'No requests with status "$_statusFilter".',
                  ),
                );
              }
              return ListView.separated(
                itemCount: requests.length,
                separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final request = requests[index];
                  return RoundedCard(
                    title: request.type,
                    icon: Icons.cleaning_services_outlined,
                    subtitle:
                        'Status: ${request.status}\nUser: ${request.userId}\nDriver: ${request.assignedDriverId ?? 'Unassigned'}',
                    onTap: () => _showSpecialRequestBottomSheet(
                      context,
                      request: request,
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _showSpecialRequestBottomSheet(
    BuildContext context, {
    required SpecialRequestModel request,
  }) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        String? selectedDriverId = request.assignedDriverId;
        String status = request.status ?? ReportStatus.pending;

        return Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            top: AppSpacing.lg,
            bottom: MediaQuery.of(context).padding.bottom + AppSpacing.lg,
          ),
          child: StatefulBuilder(
            builder: (context, setState) {
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.type,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      request.description,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (request.imagePath != null && request.imagePath!.startsWith('http'))
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.sm),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: Image.network(
                            request.imagePath!,
                            height: 160,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    if (request.location != null) ...[
                      Text(
                        'Location: ${request.location!.latitude.toStringAsFixed(4)}, ${request.location!.longitude.toStringAsFixed(4)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textMuted,
                            ),
                      ),
                      TextButton.icon(
                        onPressed: () => launchUrl(
                          Uri.parse('https://www.google.com/maps?q=${request.location!.latitude},${request.location!.longitude}'),
                          mode: LaunchMode.externalApplication,
                        ),
                        icon: const Icon(Icons.map, size: 18),
                        label: const Text('Open in Maps'),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    const Text('Assign driver'),
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      height: 120,
                      child: StreamBuilder<List<AppUser>>(
                        stream: FirebaseService.instance.driversStream(),
                        builder: (context, snapshot) {
                          final drivers = snapshot.data ?? [];
                          if (drivers.isEmpty) {
                            return const Center(
                              child: Text('No drivers available'),
                            );
                          }
                          return ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: drivers.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: AppSpacing.sm),
                            itemBuilder: (context, index) {
                              final driver = drivers[index];
                              final selected = selectedDriverId == driver.id;
                              return ChoiceChip(
                                label: Text(driver.name),
                                selected: selected,
                                onSelected: (value) {
                                  if (!value) return;
                                  setState(() => selectedDriverId = driver.id);
                                },
                              );
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const Text('Status (resolved = complete)'),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        for (final value in [
                          ReportStatus.pending,
                          ReportStatus.inProgress,
                          ReportStatus.resolved,
                        ])
                          ChoiceChip(
                            label: Text(value),
                            selected: status == value,
                            onSelected: (selected) {
                              if (!selected) return;
                              setState(() => status = value);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ElevatedButton(
                      onPressed: () async {
                        if (selectedDriverId != null) {
                          await FirebaseFirestore.instance
                              .collection('special_requests')
                              .doc(request.id)
                              .set(
                            {
                              'assignedDriverId': selectedDriverId,
                              'updatedAt': FieldValue.serverTimestamp(),
                            },
                            SetOptions(merge: true),
                          );
                        }
                        await FirebaseFirestore.instance
                            .collection('special_requests')
                            .doc(request.id)
                            .set(
                          {
                            'status': status,
                            'updatedAt': FieldValue.serverTimestamp(),
                          },
                          SetOptions(merge: true),
                        );
                        if (context.mounted) Navigator.pop(context);
                      },
                      child: const Text('Save'),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _DriversSection extends StatelessWidget {
  const _DriversSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: StreamBuilder<List<AppUser>>(
            stream: FirebaseService.instance.driversStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final drivers = snapshot.data ?? [];
              if (drivers.isEmpty) {
                return const Center(
                  child: Text('No drivers registered yet.'),
                );
              }
              return ListView.separated(
                itemCount: drivers.length,
                separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final driver = drivers[index];
                  return RoundedCard(
                    title: driver.name,
                    icon: Icons.local_shipping_outlined,
                    subtitle:
                        'Email: ${driver.email}\nStatus: ${driver.isActive ? 'Active' : 'Inactive'}',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Assign zones in municipal admin settings.'),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AdminMapSection extends StatelessWidget {
  const _AdminMapSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'All requests by location',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Expanded(
          child: StreamBuilder<List<GarbageReportModel>>(
            stream: FirebaseService.instance.allReportsStream(),
            builder: (context, reportSnapshot) {
              return StreamBuilder<List<SpecialRequestModel>>(
                stream: FirebaseService.instance.allSpecialRequestsStream(),
                builder: (context, specialSnapshot) {
                  final reports = reportSnapshot.data ?? [];
                  final specials = specialSnapshot.data ?? [];
                  final hasReports = reportSnapshot.connectionState == ConnectionState.waiting ||
                      reportSnapshot.hasData;
                  if (hasReports && reportSnapshot.connectionState == ConnectionState.waiting &&
                      !reportSnapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final allWithLocation = <_MapItem>[];
                  for (final r in reports) {
                    if (r.location != null) {
                      allWithLocation.add(_MapItem(
                        id: r.id,
                        title: r.category ?? 'Report',
                        subtitle: r.description ?? '',
                        status: r.status ?? ReportStatus.pending,
                        location: r.location!,
                        isReport: true,
                      ));
                    }
                  }
                  for (final s in specials) {
                    if (s.location != null) {
                      allWithLocation.add(_MapItem(
                        id: s.id,
                        title: s.type,
                        subtitle: s.description,
                        status: s.status ?? ReportStatus.pending,
                        location: s.location!,
                        isReport: false,
                      ));
                    }
                  }

                  if (allWithLocation.isEmpty) {
                    return const Center(
                      child: Text(
                        'No requests with location yet.\nReports and special requests will appear here.',
                        textAlign: TextAlign.center,
                      ),
                    );
                  }

                  final first = allWithLocation.first.location;
                  return Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        child: SizedBox(
                          height: 220,
                          width: double.infinity,
                          child: GoogleMap(
                            initialCameraPosition: CameraPosition(
                              target: first,
                              zoom: 11,
                            ),
                            markers: {
                              for (final item in allWithLocation)
                                Marker(
                                  markerId: MarkerId(item.id),
                                  position: item.location,
                                  infoWindow: InfoWindow(
                                    title: item.title,
                                    snippet: item.status,
                                  ),
                                ),
                            },
                            zoomControlsEnabled: false,
                            myLocationButtonEnabled: true,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Expanded(
                        child: ListView.separated(
                          itemCount: allWithLocation.length,
                          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (context, index) {
                            final item = allWithLocation[index];
                            return Card(
                              margin: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppRadius.md),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          item.isReport
                                              ? Icons.delete_sweep_outlined
                                              : Icons.cleaning_services_outlined,
                                          color: AppColors.primaryGreen,
                                          size: 20,
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Expanded(
                                          child: Text(
                                            item.title,
                                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: AppSpacing.sm,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.primaryGreen.withOpacity(0.15),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            item.status,
                                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                                  color: AppColors.primaryGreen,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      'Location: ${item.location.latitude.toStringAsFixed(4)}, ${item.location.longitude.toStringAsFixed(4)}',
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                            color: AppColors.textMuted,
                                            fontSize: 12,
                                          ),
                                    ),
                                    if (item.subtitle.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        item.subtitle,
                                        style: Theme.of(context).textTheme.bodySmall,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ShiftMonitoringSection extends StatelessWidget {
  const _ShiftMonitoringSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
          child: Text(
            'Live Driver Activity',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<ShiftModel>>(
            stream: FirebaseService.instance.allShiftsStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final shifts = snapshot.data ?? [];
              if (shifts.isEmpty) {
                return const Center(child: Text('No shifts recorded yet.'));
              }
              return ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.md),
                itemCount: shifts.length,
                separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, index) {
                  final shift = shifts[index];
                  final isActive = shift.status == ShiftStatus.active;

                  return Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: isActive ? Colors.green : Colors.grey,
                                radius: 6,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  shift.driverName,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: (isActive ? Colors.green : Colors.grey).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  shift.status.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: isActive ? Colors.green : Colors.grey,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _ShiftInfoItem(
                                label: 'Start',
                                value: _formatDateTime(shift.startTime),
                              ),
                              if (shift.endTime != null)
                                _ShiftInfoItem(
                                  label: 'End',
                                  value: _formatDateTime(shift.endTime!),
                                ),
                              _ShiftInfoItem(
                                label: 'Tasks',
                                value: '${shift.tasksCompleted}',
                              ),
                            ],
                          ),
                          if (shift.startLocation != null) ...[
                            const Divider(height: 24),
                            TextButton.icon(
                              onPressed: () => launchUrl(
                                Uri.parse('https://www.google.com/maps?q=${shift.startLocation!.latitude},${shift.startLocation!.longitude}'),
                                mode: LaunchMode.externalApplication,
                              ),
                              icon: const Icon(Icons.location_on_outlined, size: 16),
                              label: const Text('View Start Location', style: TextStyle(fontSize: 12)),
                              style: TextButton.styleFrom(padding: EdgeInsets.zero),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.day}/${dt.month} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

class _ShiftInfoItem extends StatelessWidget {
  const _ShiftInfoItem({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
      ],
    );
  }
}


