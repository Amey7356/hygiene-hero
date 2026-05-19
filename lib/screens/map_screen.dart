import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_colors.dart';
import '../config/app_sizes.dart';
import '../services/firebase_service.dart';
import '../services/location_service.dart';

// TODO: Ensure the user’s image/GIF files exist at the referenced paths in assets/images/... before shipping.

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  static const routeName = '/map';

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _locationService = const LocationService();
  final _firebaseService = FirebaseService.instance;
  final Completer<GoogleMapController> _mapController = Completer();

  StreamSubscription<List<TruckLocation>>? _truckSubscription;
  StreamSubscription<Position>? _positionSubscription;
  StreamSubscription<List<GarbageReport>>? _garbageReportsSubscription;

  LatLng? _userLocation;
  LatLng? _userMarker;
  Set<Marker> _truckMarkers = {};
  Set<Marker> _garbageReportMarkers = {};
  List<TruckLocation> _truckLocations = [];
  bool _mapReady = false;
  bool _permissionGranted = false;
  bool _isInitializing = true;
  String? _errorMessage;
  bool _gpsEnabled = false;
  bool _canShowMap = false; // Guard to prevent showing map until ready
  DateTime? _lastPositionUpdate; // For throttling position updates
  DateTime? _lastTruckUpdate; // For throttling truck marker updates
  DateTime? _lastGarbageReportUpdate; // For throttling garbage report marker updates

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    setState(() {
      _isInitializing = true;
      _errorMessage = null;
      _canShowMap = false;
    });

    try {
      // Check platform support
      if (!kIsWeb && !Platform.isAndroid && !Platform.isIOS) {
        if (!mounted) return;
        setState(() {
          _isInitializing = false;
          _errorMessage = 'Maps are only supported on Android and iOS devices.';
        });
        return;
      }

      // Check GPS service
      final serviceEnabled = await _locationService.isServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _gpsEnabled = false;
          _isInitializing = false;
          _errorMessage = 'GPS is disabled. Please enable location services.';
        });
        _showGpsDialog();
        return;
      }

      setState(() => _gpsEnabled = true);

      // Request permission
      final permissionGranted = await _locationService.ensurePermission();
      if (!permissionGranted) {
        if (!mounted) return;
        setState(() {
          _permissionGranted = false;
          _isInitializing = false;
          _errorMessage = 'Location permission is required to show your location and nearby trucks.';
        });
        _showPermissionDialog();
        return;
      }

      setState(() => _permissionGranted = true);

      // Get initial position
      try {
        final position = await _locationService.getCurrentPosition();
        final latLng = _locationService.positionToLatLng(position);
        setState(() {
          _userLocation = latLng;
          _userMarker = latLng;
        });
      } catch (e) {
        debugPrint('Error getting initial position: $e');
        // Use default location if current position fails
        setState(() {
          _userLocation = const LatLng(16.7020, 74.2400); // Default: Kolhapur HQ
        });
      }

      // Watch position updates - throttle updates to reduce rendering load
      _positionSubscription = _locationService.watchPosition().listen(
        (Position position) {
          if (mounted) {
            // Throttle position updates to once per 2 seconds to reduce rendering
            final now = DateTime.now();
            if (_lastPositionUpdate == null || 
                now.difference(_lastPositionUpdate!) > const Duration(seconds: 2)) {
              _lastPositionUpdate = now;
              setState(() {
                _userLocation = _locationService.positionToLatLng(position);
              });
            }
          }
        },
        onError: (error) {
          debugPrint('Position stream error: $error');
        },
      );

      // Watch truck locations from Firestore (with null checks and throttling)
      if (FirebaseService.isInitialized) {
        _truckSubscription = _firebaseService.truckLocationsStream().listen(
          (locations) {
            if (!mounted) return;
            // Throttle truck marker updates to reduce rendering load
            final now = DateTime.now();
            if (_lastTruckUpdate == null || 
                now.difference(_lastTruckUpdate!) > const Duration(seconds: 3)) {
              _lastTruckUpdate = now;
              try {
                final markers = locations
                    .where((location) => location.position != null)
                    .map(
                      (location) {
                        final title = location.driverName != null
                            ? 'Driver: ${location.driverName}'
                            : 'Truck ${location.truckId}';
                        return Marker(
                          markerId: MarkerId('truck-${location.truckId}'),
                          position: location.position!,
                          infoWindow: InfoWindow(
                            title: title,
                            snippet: location.updatedAt != null
                                ? 'Updated ${_formatTime(location.updatedAt!)}'
                                : 'Live location',
                          ),
                          icon: BitmapDescriptor.defaultMarkerWithHue(
                            BitmapDescriptor.hueAzure,
                          ),
                        );
                      },
                    )
                    .toSet();

                setState(() {
                  _truckMarkers = markers;
                  _truckLocations = locations;
                });
              } catch (e) {
                debugPrint('Error processing truck locations: $e');
              }
            }
          },
          onError: (error) {
            if (!mounted) return;
            debugPrint('Truck stream error: $error');
            // Don't show error to user - just log it
          },
        );

        // Watch garbage reports from Firestore
        _garbageReportsSubscription = _firebaseService.garbageReportsStream().listen(
          (reports) {
            if (!mounted) return;
            // Throttle garbage report marker updates to reduce rendering load
            final now = DateTime.now();
            if (_lastGarbageReportUpdate == null || 
                now.difference(_lastGarbageReportUpdate!) > const Duration(seconds: 3)) {
              _lastGarbageReportUpdate = now;
              try {
                final markers = reports
                    .where((report) => report.location != null)
                    .map(
                      (report) {
                        final statusColor = report.status == 'pending'
                            ? BitmapDescriptor.hueRed
                            : report.status == 'in_progress'
                                ? BitmapDescriptor.hueOrange
                                : BitmapDescriptor.hueGreen;
                        
                        final categoryText = report.category ?? 'Garbage Report';

                        return Marker(
                          markerId: MarkerId('garbage-${report.id}'),
                          position: report.location!,
                          onTap: () => _showReportDetails(report),
                          infoWindow: InfoWindow(
                            title: categoryText,
                            snippet: report.description,
                          ),
                          icon: BitmapDescriptor.defaultMarkerWithHue(statusColor),
                        );                      },
                    )
                    .toSet();

                setState(() {
                  _garbageReportMarkers = markers;
                });
              } catch (e) {
                debugPrint('Error processing garbage reports: $e');
              }
            }
          },
          onError: (error) {
            if (!mounted) return;
            debugPrint('Garbage reports stream error: $error');
            // Don't show error to user - just log it
          },
        );
      } else {
        debugPrint('Firebase not initialized - truck locations and garbage reports unavailable');
      }

      // All checks passed - allow map to show
      setState(() {
        _isInitializing = false;
        _canShowMap = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = 'Failed to initialize map: ${e.toString()}';
        _canShowMap = false;
      });
    }
  }

  void _showPermissionDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Location Permission Needed'),
        content: const Text(
          'Hygiene Hero requires location access to show your home and nearby trucks. Please enable permissions in Settings.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Geolocator.openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context); // Go back to home
            },
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showGpsDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Enable GPS'),
        content: const Text(
          'Location services are turned off. Enable GPS to see live updates and track trucks.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Geolocator.openLocationSettings();
            },
            child: const Text('Open Settings'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context); // Go back to home
            },
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Future<void> _recenterOnUser() async {
    if (!_mapController.isCompleted || _userLocation == null) return;
    try {
      final controller = await _mapController.future;
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(_userLocation!, 16),
      );
    } catch (e) {
      debugPrint('Error recentering on user: $e');
    }
  }

  void _showReportDetails(GarbageReport report) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.borderLight,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.delete_sweep_rounded, color: AppColors.primaryGreen, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.category ?? 'Garbage Report',
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: -0.5),
                      ),
                      Text(
                        'Status: ${report.status?.toUpperCase()}',
                        style: TextStyle(
                          color: report.status == 'pending' ? AppColors.error : AppColors.success,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (report.imagePath != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.network(
                    report.imagePath!,
                    fit: BoxFit.cover,
                    errorBuilder: (ctx, _, __) => Container(
                      color: AppColors.background,
                      child: const Icon(Icons.broken_image_outlined, color: AppColors.textMuted, size: 40),
                    ),
                    loadingBuilder: (ctx, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        color: AppColors.background,
                        child: const Center(child: CircularProgressIndicator()),
                      );
                    },
                  ),
                ),
              ),
            const SizedBox(height: 20),
            const Text(
              'Description',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 4),
            Text(
              report.description ?? 'No additional details provided.',
              style: const TextStyle(fontSize: 14, height: 1.5, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 32),
            if (report.status == 'pending')
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Municipal staff have been notified of this specific report.')),
                  );
                },
                icon: const Icon(Icons.notifications_active_rounded),
                label: const Text('Priority Cleanup Alert'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Future<void> _recenterOnNearestTruck() async {
    if (!_mapController.isCompleted || _userLocation == null) return;
    if (_truckMarkers.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No trucks found nearby.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    try {
      final nearest = _truckMarkers.reduce((current, next) {
        final currentDistance = _distanceBetween(current.position, _userLocation!);
        final nextDistance = _distanceBetween(next.position, _userLocation!);
        return currentDistance < nextDistance ? current : next;
      });

      final controller = await _mapController.future;
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(nearest.position, 16),
      );
    } catch (e) {
      debugPrint('Error recentering on truck: $e');
    }
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  double _distanceBetween(LatLng a, LatLng b) {
    return sqrt(pow(a.latitude - b.latitude, 2) + pow(a.longitude - b.longitude, 2));
  }

  TruckLocation? get _nearestTruck {
    final origin = _userLocation ?? _truckLocations.firstWhere(
      (truck) => truck.position != null,
      orElse: () => const TruckLocation(truckId: 'unknown'),
    ).position;

    if (origin == null) return null;

    final validTrucks = _truckLocations.where((truck) => truck.position != null).toList();
    if (validTrucks.isEmpty) return null;

    return validTrucks.reduce((current, next) {
      final currentDistance = _distanceBetween(current.position!, origin);
      final nextDistance = _distanceBetween(next.position!, origin);
      return currentDistance <= nextDistance ? current : next;
    });
  }

  Future<void> _focusOnTruck(TruckLocation truck) async {
    if (truck.position == null || !_mapController.isCompleted) return;
    final controller = await _mapController.future;
    await controller.animateCamera(
      CameraUpdate.newLatLngZoom(truck.position!, 16),
    );
  }

  Future<void> _openLocationInExternalMaps(LatLng target, {String? label}) async {
    final labelFragment = label != null ? '%20${Uri.encodeComponent(label)}' : '';
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${target.latitude},${target.longitude}$labelFragment',
    );
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open Google Maps on this device.'),
        ),
      );
    }
  }

  String _formatTimestamp(DateTime? timestamp) {
    if (timestamp == null) return 'Last update unavailable';
    final diff = DateTime.now().difference(timestamp);
    if (diff.inMinutes < 1) return 'Updated just now';
    if (diff.inMinutes < 60) return 'Updated ${diff.inMinutes} min ago';
    if (diff.inHours < 24) return 'Updated ${diff.inHours} hr ago';
    return 'Updated ${diff.inDays} day${diff.inDays == 1 ? '' : 's'} ago';
  }

  void _showTruckListSheet() {
    if (_truckLocations.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No live trucks available right now.'),
        ),
      );
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (_) {
        final trucksWithPositions =
            _truckLocations.where((truck) => truck.position != null).toList();
        if (trucksWithPositions.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Center(
              child: Text(
                'No trucks have shared GPS coordinates yet.',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.lg,
              right: AppSpacing.lg,
              bottom: AppSpacing.lg,
              top: AppSpacing.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Active Municipal Trucks',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: AppSpacing.md),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: trucksWithPositions.length,
                    separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (_, index) {
                      final truck = trucksWithPositions[index];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.primaryGreen.withOpacity(0.1),
                            child: const Icon(
                              Icons.local_shipping_outlined,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                          title: Text(
                            'Truck ${truck.truckId}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(_formatTimestamp(truck.updatedAt)),
                          trailing: IconButton(
                            tooltip: 'Open in Google Maps',
                            icon: const Icon(Icons.map_outlined),
                            onPressed: () => _openLocationInExternalMaps(
                              truck.position!,
                              label: 'Truck ${truck.truckId}',
                            ),
                          ),
                          onTap: () {
                            Navigator.pop(context);
                            _focusOnTruck(truck);
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTruckLocatorPanel(BuildContext context) {
    final nearest = _nearestTruck;
    final hasTruckPosition = nearest?.position != null;
    final subtitle = nearest == null
        ? 'Waiting for municipal trucks to come online'
        : _formatTimestamp(nearest.updatedAt);

    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.primaryGreen.withOpacity(0.1),
                child: const Icon(
                  Icons.local_shipping_outlined,
                  color: AppColors.primaryGreen,
                  size: 28,
                ),
              ),
              title: const Text(
                'Nearest Municipal Truck',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.open_in_new),
              onTap: hasTruckPosition
                  ? () => _openLocationInExternalMaps(
                        nearest!.position!,
                        label: 'Truck ${nearest.truckId}',
                      )
                  : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              hasTruckPosition
                  ? 'Open in Google Maps to navigate exactly like the Municipal Office directions.'
                  : 'We will show live truck navigation links once a driver shares GPS.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
            if (_truckLocations.where((truck) => truck.position != null).length > 1) ...[
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _showTruckListSheet,
                  icon: const Icon(Icons.list_alt),
                  label: const Text('View all trucks'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
  Future<void> _updateHomeLocation(LatLng position) async {
    setState(() => _userMarker = position);
    try {
      if (FirebaseService.isInitialized) {
        await _firebaseService.saveHomeLocation(position);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Home location updated.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save location: ${error.message ?? 'Unknown error'}'),
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save location: ${e.toString()}'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  void dispose() {
    _truckSubscription?.cancel();
    _positionSubscription?.cancel();
    _garbageReportsSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Truck Live Map'),
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.circle,
                    size: 8,
                    color: _permissionGranted ? Colors.green : Colors.grey,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'Live updates',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isInitializing) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: AppSpacing.lg),
            Text('Initializing map...'),
          ],
        ),
      );
    }

    if (_errorMessage != null && !_permissionGranted) {
      return _buildErrorState();
    }

    // Only show map if all preconditions are met
    if (!_canShowMap) {
      return _buildErrorState();
    }

    // Use default location if user location is not available
    final mapCenter = _userLocation ?? const LatLng(16.7020, 74.2400); // Default: Kolhapur HQ

    return Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            'assets/images/backgrounds/back.png',
            fit: BoxFit.cover,
          ),
        ),
        Positioned.fill(
          child: Container(
            color: Colors.white.withOpacity(0.1),
          ),
        ),
        // Only render GoogleMap when ready
        if (_canShowMap)
          GoogleMap(
            onMapCreated: (controller) {
              if (!_mapController.isCompleted) {
                _mapController.complete(controller);
              }
              setState(() => _mapReady = true);
            },
            initialCameraPosition: CameraPosition(
              target: mapCenter,
              zoom: 14,
            ),
            myLocationEnabled: _permissionGranted,
            myLocationButtonEnabled: false,
            mapType: MapType.normal,
            zoomControlsEnabled: false,
            // Performance optimizations to reduce ImageReader warnings
            minMaxZoomPreference: const MinMaxZoomPreference(8.0, 20.0),
            compassEnabled: false,
            mapToolbarEnabled: false,
            rotateGesturesEnabled: true,
            scrollGesturesEnabled: true,
            tiltGesturesEnabled: false, // Disable tilt to reduce rendering load
            zoomGesturesEnabled: true,
            markers: {
              if (_userMarker != null)
                Marker(
                  markerId: const MarkerId('user-home'),
                  position: _userMarker!,
                  draggable: true,
                  infoWindow: const InfoWindow(title: 'Your saved location'),
                  onDragEnd: _updateHomeLocation,
                  icon: BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueGreen,
                  ),
                ),
              ..._truckMarkers,
              ..._garbageReportMarkers,
            },
            onLongPress: _updateHomeLocation,
            onTap: (LatLng position) {
              _updateHomeLocation(position);
            },
          ),
        Positioned(
          top: AppSpacing.lg,
          left: AppSpacing.lg,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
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
                  'assets/images/gifs/house.gif',
                  width: 40,
                  height: 40,
                  fit: BoxFit.cover,
                ),
                const SizedBox(width: AppSpacing.sm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Saved home',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Drag the green pin to update.',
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
        // Control buttons
        Positioned(
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          bottom: AppSpacing.lg + MediaQuery.of(context).padding.bottom,
          child: _buildTruckLocatorPanel(context),
        ),
        Positioned(
          right: AppSpacing.lg,
          bottom: AppSpacing.xxl,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FloatingActionButton.small(
                heroTag: 'recenter-user',
                onPressed: _recenterOnUser,
                tooltip: 'Center on my location',
                child: const Icon(Icons.my_location),
              ),
              const SizedBox(height: AppSpacing.md),
              FloatingActionButton.small(
                heroTag: 'recenter-truck',
                onPressed: _recenterOnNearestTruck,
                tooltip: 'Find nearest truck',
                child: const Icon(Icons.local_shipping_outlined),
              ),
            ],
          ),
        ),
    // Loading overlay - show until map is ready
    if (!_mapReady)
      Container(
        color: Colors.white.withOpacity(0.95),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 48,
                  height: 48,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Powering up the Live Map...',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: AppSpacing.md),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
                  child: Text(
                    'If the map stays blank, please ensure your Google Maps API Key is configured in android/gradle.properties.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                          height: 1.5,
                        ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                OutlinedButton.icon(
                  onPressed: () => setState(() => _mapReady = true),
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('Try to show anyway'),
                ),
              ],
            ),
          ),
                  ),
                ),
                
                // External App Shortcut - "Open like the office one"
                Positioned(
                  right: 20,
                  bottom: 120,
                  child: FloatingActionButton.small(
                    heroTag: 'external_map',
                    onPressed: () async {
                      final lat = _userLocation?.latitude ?? 16.7020;
                      final lng = _userLocation?.longitude ?? 74.2400;
                      final url = 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
                      final uri = Uri.parse(url);
                      if (await canLaunchUrl(uri)) {
                        await launchUrl(uri, mode: LaunchMode.externalApplication);
                      }
                    },
                    backgroundColor: Colors.white,
                    elevation: 4,
                    child: const Icon(Icons.open_in_new_rounded, color: AppColors.primaryGreen, size: 20),
                  ),
                ),
              ],
            );
          }
          Widget _buildErrorState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.location_off,
                  size: 64,
                  color: AppColors.error,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Location Access Required',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.md),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  child: Text(
                    _errorMessage ?? 'Location permission is required to use this feature.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                    textAlign: TextAlign.center,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                ElevatedButton.icon(
                  onPressed: () {
                    if (!_gpsEnabled) {
                      Geolocator.openLocationSettings();
                    } else {
                      Geolocator.openAppSettings();
                    }
                  },
                  icon: const Icon(Icons.settings),
                  label: const Text('Open Settings'),
                ),
                const SizedBox(height: AppSpacing.md),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Go Back'),
                ),
                const SizedBox(height: AppSpacing.md),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _isInitializing = true;
                      _errorMessage = null;
                    });
                    _initialize();
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
