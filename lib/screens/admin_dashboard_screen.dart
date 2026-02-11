import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../config/app_colors.dart';
import '../config/app_sizes.dart';
import '../config/dimens.dart';
import '../models/report_model.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';
import '../widgets/rounded_card.dart';
import 'login_screen.dart';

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
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Dashboard'),
          actions: [
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout_rounded),
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                if (!mounted) return;
                Navigator.of(context).pushNamedAndRemoveUntil(
                  LoginScreen.routeName,
                  (route) => false,
                );
              },
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Users'),
              Tab(text: 'Reports'),
              Tab(text: 'Special Requests'),
              Tab(text: 'Drivers'),
            ],
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: AppDimens.screenPadding(context),
            child: const TabBarView(
              children: [
                _UserManagementSection(),
                _GarbageRequestsSection(),
                _SpecialRequestsSection(),
                _DriversSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UserManagementSection extends StatelessWidget {
  const _UserManagementSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton.icon(
            onPressed: () => _showCreateDriverDialog(context),
            icon: const Icon(Icons.directions_bus_filled_rounded),
            label: const Text('Create Driver'),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Expanded(
          child: StreamBuilder<List<AppUser>>(
            stream: FirebaseService.instance.usersStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final users = snapshot.data ?? [];
              if (users.isEmpty) {
                return const Center(
                  child: Text('No users found yet.'),
                );
              }
              return ListView.separated(
                itemCount: users.length,
                separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final user = users[index];
                  return RoundedCard(
                    title: user.name,
                    icon: Icons.person_outline,
                    subtitle:
                        '${user.email}\nRole: ${user.role} • Active: ${user.isActive ? 'Yes' : 'No'}',
                    onTap: () => _showUserActionsBottomSheet(context, user),
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const Text(
          'TODO(admin): Add pagination and search for large user lists.',
          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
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
                  if (context.mounted) Navigator.of(context).pop();
                } catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to create driver: $e')),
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

class _GarbageRequestsSection extends StatelessWidget {
  const _GarbageRequestsSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: StreamBuilder<List<GarbageReportModel>>(
            stream: FirebaseService.instance.allReportsStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final reports = snapshot.data ?? [];
              if (reports.isEmpty) {
                return const Center(
                  child: Text('No garbage reports yet.'),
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
        const SizedBox(height: AppSpacing.md),
        const Text(
          'TODO(admin): Add filters (Pending/In Progress/Resolved) and date range.',
          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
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
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    report.category ?? 'Garbage Report',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    report.description ?? '',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.lg),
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
              );
            },
          ),
        );
      },
    );
  }
}

class _SpecialRequestsSection extends StatelessWidget {
  const _SpecialRequestsSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: StreamBuilder<List<SpecialRequestModel>>(
            stream: FirebaseService.instance.allSpecialRequestsStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final requests = snapshot.data ?? [];
              if (requests.isEmpty) {
                return const Center(
                  child: Text('No special pickup requests yet.'),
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
        const SizedBox(height: AppSpacing.md),
        const Text(
          'TODO(admin): Add bulk actions for resolving or cancelling requests.',
          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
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
              return Column(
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
                  const SizedBox(height: AppSpacing.lg),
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
                      // TODO(dispatch): Allow assigning areas/zones to drivers.
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Driver area assignment coming soon.'),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const Text(
          'TODO(fleet): Show last known GPS location and online/offline status.',
          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
      ],
    );
  }
}


