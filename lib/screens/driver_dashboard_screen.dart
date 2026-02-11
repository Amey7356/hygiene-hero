import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../config/app_colors.dart';
import '../config/app_sizes.dart';
import '../config/dimens.dart';
import '../models/report_model.dart';
import '../services/firebase_service.dart';
import '../widgets/rounded_card.dart';
import 'login_screen.dart';

// TODO: Ensure the user’s image files are copied into assets/images/... with the correct filenames.

class DriverDashboardScreen extends StatefulWidget {
  const DriverDashboardScreen({super.key});

  static const routeName = '/driver-dashboard';

  @override
  State<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends State<DriverDashboardScreen> {
  LatLng? _driverPosition; // TODO(gps): Wire up real GPS tracking.

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Driver Dashboard'),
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
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/backgrounds/back.png',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(
              color: Colors.white.withOpacity(0.9),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: AppDimens.screenPadding(context),
                    child: _AssignedTasksList(
                      onOpenTask: (report) =>
                          _showTaskDetailBottomSheet(context, report: report),
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: AppDimens.screenPadding(context).horizontal,
                      right: AppDimens.screenPadding(context).horizontal,
                      bottom: AppSpacing.lg +
                          MediaQuery.of(context).padding.bottom,
                    ),
                    child: _DriverMapView(
                      driverPosition: _driverPosition,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showTaskDetailBottomSheet(
    BuildContext context, {
    required GarbageReportModel report,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        String status = report.status ?? ReportStatus.pending;
        bool isSubmitting = false;

        return Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            top: AppSpacing.lg,
            bottom: MediaQuery.of(context).padding.bottom + AppSpacing.lg,
          ),
          child: StatefulBuilder(
            builder: (context, setState) {
              Future<void> updateStatus(String newStatus) async {
                if (isSubmitting) return;
                setState(() => isSubmitting = true);
                try {
                  if (newStatus == ReportStatus.resolved) {
                    await FirebaseService.instance.completeDriverTask(
                      report: report,
                    );
                  } else {
                    await FirebaseService.instance.updateReportStatus(
                      reportId: report.id,
                      status: newStatus,
                    );
                  }
                  if (context.mounted) {
                    setState(() => status = newStatus);
                    Navigator.pop(context);
                  }
                } catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to update task: $e')),
                  );
                  setState(() => isSubmitting = false);
                }
              }

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    report.category ?? 'Garbage Task',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (report.description != null &&
                      report.description!.isNotEmpty)
                    Text(
                      report.description!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Status: $status',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (report.imagePath != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: Image.network(
                        report.imagePath!,
                        fit: BoxFit.cover,
                        height: 160,
                        width: double.infinity,
                        errorBuilder: (_, __, ___) =>
                            const SizedBox.shrink(), // Ignore broken images
                      ),
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: status == ReportStatus.resolved || isSubmitting
                              ? null
                              : () => updateStatus(ReportStatus.inProgress),
                          child: const Text('Start Task'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: status == ReportStatus.resolved || isSubmitting
                              ? null
                              : () => updateStatus(ReportStatus.resolved),
                          child: const Text('Mark Completed'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'On completion, the citizen and admin will be notified.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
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

class _AssignedTasksList extends StatelessWidget {
  const _AssignedTasksList({
    required this.onOpenTask,
  });

  final void Function(GarbageReportModel report) onOpenTask;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<GarbageReportModel>>(
      stream: FirebaseService.instance.driverAssignedReportsStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final tasks = snapshot.data ?? [];
        if (tasks.isEmpty) {
          return Center(
            child: Text(
              'No assigned tasks right now.\nYou’ll see new pickups here once the admin assigns them.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          );
        }
        return ListView.separated(
          itemCount: tasks.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final report = tasks[index];
            return RoundedCard(
              title: report.category ?? 'Garbage Task',
              icon: Icons.delete_sweep_outlined,
              subtitle:
                  'Status: ${report.status}\nTap for details and navigation.',
              onTap: () => onOpenTask(report),
            );
          },
        );
      },
    );
  }
}

class _DriverMapView extends StatelessWidget {
  const _DriverMapView({
    required this.driverPosition,
  });

  final LatLng? driverPosition;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        color: AppColors.cardBackground,
        child: Stack(
          children: [
            Positioned.fill(
              child: StreamBuilder<List<GarbageReportModel>>(
                stream: FirebaseService.instance.driverAssignedReportsStream(),
                builder: (context, snapshot) {
                  final tasks = snapshot.data ?? [];

                  // Basic empty state
                  if (tasks.isEmpty && driverPosition == null) {
                    return const Center(
                      child: Text('No task locations to show yet.'),
                    );
                  }

                  final markers = <Marker>{};
                  for (final report in tasks) {
                    if (report.location == null) continue;
                    markers.add(
                      Marker(
                        markerId: MarkerId(report.id),
                        position: report.location!,
                        infoWindow: InfoWindow(
                          title: report.category ?? 'Task',
                          snippet: report.status,
                        ),
                      ),
                    );
                  }

                  LatLng initialTarget;
                  if (driverPosition != null) {
                    initialTarget = driverPosition!;
                  } else if (tasks.isNotEmpty && tasks.first.location != null) {
                    initialTarget = tasks.first.location!;
                  } else {
                    initialTarget = const LatLng(0, 0);
                  }

                  return GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: initialTarget,
                      zoom: 12,
                    ),
                    markers: markers,
                    myLocationEnabled: driverPosition != null,
                    myLocationButtonEnabled: true,
                    zoomControlsEnabled: false,
                  );
                },
              ),
            ),
            Positioned(
              top: AppSpacing.md,
              right: AppSpacing.md,
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/images/gifs/Animation - 1709905578531.gif',
                      width: 32,
                      height: 32,
                      fit: BoxFit.cover,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Stay Online',
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        Text(
                          'Go offline once tasks are done.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


