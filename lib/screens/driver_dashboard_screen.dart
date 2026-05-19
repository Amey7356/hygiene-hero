import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_colors.dart';
import '../config/app_sizes.dart';
import '../config/dimens.dart';
import '../models/report_model.dart';
import '../models/shift_model.dart';
import '../services/firebase_service.dart';
import '../services/location_service.dart';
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
  LatLng? _driverPosition;
  Timer? _locationUpdateTimer;

  @override
  void initState() {
    super.initState();
    _fetchDriverPosition();
  }

  @override
  void dispose() {
    _locationUpdateTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchDriverPosition() async {
    final locationService = const LocationService();
    if (await locationService.ensurePermission()) {
      try {
        final pos = await locationService.getCurrentPosition();
        if (mounted) {
          final latLng = locationService.positionToLatLng(pos);
          setState(() => _driverPosition = latLng);
          await _publishDriverLocation(latLng);
          _locationUpdateTimer?.cancel();
          _locationUpdateTimer = Timer.periodic(
            const Duration(seconds: 15),
            (_) => _refreshAndPublishLocation(),
          );
        }
      } catch (_) {
        if (mounted) {
          setState(() => _driverPosition = const LatLng(18.52, 73.86));
          await _publishDriverLocation(const LatLng(18.52, 73.86));
        }
      }
    } else if (mounted) {
      setState(() => _driverPosition = const LatLng(18.52, 73.86));
    }
  }

  Future<void> _publishDriverLocation(LatLng position) async {
    try {
      await FirebaseService.instance.updateDriverLocation(position);
    } catch (e) {
      debugPrint('Driver location update failed: $e');
    }
  }

  Future<void> _refreshAndPublishLocation() async {
    const locationService = LocationService();
    try {
      final pos = await locationService.getCurrentPosition();
      final latLng = locationService.positionToLatLng(pos);
      if (mounted) {
        setState(() => _driverPosition = latLng);
        await _publishDriverLocation(latLng);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Driver Console',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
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
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white,
                    AppColors.primaryGreen.withOpacity(0.05),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: _ShiftControlCard(driverPosition: _driverPosition),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Row(
                    children: [
                      Icon(Icons.assignment_turned_in_rounded, color: AppColors.primaryGreen, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Assigned Tasks',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: AppDimens.screenPadding(context),
                    child: _AssignedTasksList(
                      driverPosition: _driverPosition,
                      onOpenTask: (report) =>
                          _showTaskDetailBottomSheet(context, report: report),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppDimens.screenPadding(context).horizontal,
                    AppSpacing.sm,
                    AppDimens.screenPadding(context).horizontal,
                    0,
                  ),
                  child: Text(
                    'Request locations on map',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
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

class _ShiftControlCard extends StatelessWidget {
  const _ShiftControlCard({required this.driverPosition});
  final LatLng? driverPosition;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<ShiftModel?>(
      stream: FirebaseService.instance.currentShiftStream(),
      builder: (context, snapshot) {
        final currentShift = snapshot.data;
        final isActive = currentShift != null;

        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: (isActive ? Colors.green : Colors.grey).withOpacity(0.1),
                      child: Icon(
                        isActive ? Icons.timer : Icons.timer_off,
                        color: isActive ? Colors.green : Colors.grey,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isActive ? 'Shift Active' : 'Off Duty',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            isActive
                                ? 'Started at: ${_formatTime(currentShift.startTime)}'
                                : 'Ready for your next shift?',
                            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isActive ? Colors.red : AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: driverPosition == null
                          ? null
                          : () async {
                              if (isActive) {
                                await FirebaseService.instance.endShift(currentShift.id, driverPosition!);
                              } else {
                                await FirebaseService.instance.startShift(driverPosition!);
                              }
                            },
                      child: Text(isActive ? 'End Shift' : 'Start Shift'),
                    ),
                  ],
                ),
                if (isActive) ...[
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _ShiftStat(
                        icon: Icons.check_circle_outline,
                        label: 'Tasks Done',
                        value: '${currentShift.tasksCompleted}',
                      ),
                      _ShiftStat(
                        icon: Icons.location_on_outlined,
                        label: 'Current Zone',
                        value: 'City Center', // Simplified for now
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}

void _openInMaps(LatLng location) {
  launchUrl(
    Uri.parse('https://www.google.com/maps?q=${location.latitude},${location.longitude}'),
    mode: LaunchMode.externalApplication,
  );
}

class _ShiftStat extends StatelessWidget {
  const _ShiftStat({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 20, color: AppColors.primaryGreen),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
      ],
    );
  }
}


class _AssignedTasksList extends StatelessWidget {
  const _AssignedTasksList({
    required this.onOpenTask,
    this.driverPosition,
  });

  final void Function(GarbageReportModel report) onOpenTask;
  final LatLng? driverPosition;

  double _calculateDistance(LatLng p1, LatLng p2) {
    return (p1.latitude - p2.latitude) * (p1.latitude - p2.latitude) +
        (p1.longitude - p2.longitude) * (p1.longitude - p2.longitude);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<GarbageReportModel>>(
      stream: FirebaseService.instance.driverAssignedReportsStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        var tasks = snapshot.data ?? [];
        
        // Sort tasks by proximity to driver
        if (driverPosition != null && tasks.isNotEmpty) {
          tasks.sort((a, b) {
            if (a.location == null) return 1;
            if (b.location == null) return -1;
            final distA = _calculateDistance(driverPosition!, a.location!);
            final distB = _calculateDistance(driverPosition!, b.location!);
            return distA.compareTo(distB);
          });
        }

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
            final loc = report.location;
            final locStr = loc != null
                ? 'Location: ${loc.latitude.toStringAsFixed(4)}, ${loc.longitude.toStringAsFixed(4)}'
                : 'Location: —';
            return Card(
              clipBehavior: Clip.antiAlias,
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.xl),
              ),
              child: InkWell(
                onTap: () => onOpenTask(report),
                borderRadius: BorderRadius.circular(AppRadius.xl),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: AppColors.primaryGreen.withOpacity(0.12),
                            child: const Icon(
                              Icons.delete_sweep_outlined,
                              color: AppColors.primaryGreen,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  report.category ?? 'Garbage Task',
                                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                Text(
                                  'Status: ${report.status}',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        locStr,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                      ),
                      if (loc != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        TextButton.icon(
                          onPressed: () => _openInMaps(loc),
                          icon: const Icon(Icons.map, size: 18),
                          label: const Text('Open in Maps'),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(0, 32),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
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
                  final polylines = <Polyline>{};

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
                        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
                      ),
                    );

                    if (driverPosition != null) {
                      polylines.add(
                        Polyline(
                          polylineId: PolylineId('route_${report.id}'),
                          points: [driverPosition!, report.location!],
                          color: AppColors.primaryGreen.withOpacity(0.5),
                          width: 4,
                          patterns: [PatternItem.dash(10), PatternItem.gap(10)],
                        ),
                      );
                    }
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
                    polylines: polylines,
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


