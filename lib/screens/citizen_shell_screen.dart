import 'dart:async';
import 'dart:math' show cos, sqrt, asin, pow;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../config/app_colors.dart';
import '../services/firebase_service.dart';
import '../widgets/disposal_guide_sheet.dart';
import 'contact_screen.dart';
import 'home_screen.dart';
import 'map_screen.dart';
import 'track_requests_screen.dart';

/// Allows child screens to switch the bottom nav tab (e.g. Home taps "Map" -> switch to Map tab).
class CitizenShellScope extends InheritedWidget {
  const CitizenShellScope({
    super.key,
    required this.currentIndex,
    required this.onTabTapped,
    required super.child,
  });

  final int currentIndex;
  final void Function(int index) onTabTapped;

  static CitizenShellScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<CitizenShellScope>();
  }

  @override
  bool updateShouldNotify(CitizenShellScope oldWidget) =>
      currentIndex != oldWidget.currentIndex;
}

/// Citizen main shell with bottom navigation: Home, Map, Track, Contact.
class CitizenShellScreen extends StatefulWidget {
  const CitizenShellScreen({super.key});

  static const routeName = '/citizen-shell';

  @override
  State<CitizenShellScreen> createState() => _CitizenShellScreenState();
}

class _CitizenShellScreenState extends State<CitizenShellScreen> {
  int _currentIndex = 0;
  bool _hasShownRouteSnackBar = false;
  late PageController _pageController;

  StreamSubscription? _proximitySubscription;
  final Set<String> _notifiedTrucks = {};

  static const _tabs = [
    _TabItem(label: 'Home', icon: Icons.home_rounded, page: HomeScreen()),
    _TabItem(label: 'Map', icon: Icons.map_rounded, page: MapScreen()),
    _TabItem(label: 'Track', icon: Icons.list_alt_rounded, page: TrackRequestsScreen()),
    _TabItem(label: 'Contact', icon: Icons.support_agent_rounded, page: ContactScreen()),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
    _setupProximityAlerts();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _proximitySubscription?.cancel();
    super.dispose();
  }

  double _calculateDistance(LatLng p1, LatLng p2) {
    const p = 0.017453292519943295;
    final a = 0.5 - cos((p2.latitude - p1.latitude) * p) / 2 +
        cos(p1.latitude * p) * cos(p2.latitude * p) *
        (1 - cos((p2.longitude - p1.longitude) * p)) / 2;
    return 12742000 * asin(sqrt(a));
  }

  void _setupProximityAlerts() {
    if (!FirebaseService.isInitialized) return;

    _proximitySubscription = FirebaseService.instance.truckLocationsStream().listen((locations) async {
      if (!mounted) return;
      final user = FirebaseService.instance.currentUser;
      if (user == null) return;

      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        final data = doc.data();
        if (data == null || data['homeLocation'] == null) return;

        final GeoPoint home = data['homeLocation'];
        final homeLatLng = LatLng(home.latitude, home.longitude);

        for (final truck in locations) {
          if (truck.position == null) continue;
          final dist = _calculateDistance(homeLatLng, truck.position!);
          
          if (dist < 500 && !_notifiedTrucks.contains(truck.truckId)) {
            _notifiedTrucks.add(truck.truckId);
            _showProximityAlert(truck);
            Future.delayed(const Duration(minutes: 15), () => _notifiedTrucks.remove(truck.truckId));
          }
        }
      } catch (e) {
        debugPrint('Proximity alert error: $e');
      }
    });
  }

  void _showProximityAlert(TruckLocation truck) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 10),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primaryGreen,
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.local_shipping_rounded, color: Colors.white, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Truck Approaching!', style: TextStyle(fontWeight: FontWeight.w800, color: Colors.white)),
                    Text('A municipal truck will reach your location in about 5 mins.', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.9))),
                  ],
                ),
              ),
              TextButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  _onTabTapped(1);
                },
                child: const Text('TRACK', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onTabTapped(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Show SnackBar from route arguments (e.g. after register)
    if (!_hasShownRouteSnackBar) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Map && args['snackBarMessage'] != null) {
        _hasShownRouteSnackBar = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(args['snackBarMessage'] as String),
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        });
      }
    }

    return CitizenShellScope(
      currentIndex: _currentIndex,
      onTabTapped: _onTabTapped,
      child: Scaffold(
        body: PageView(
          controller: _pageController,
          onPageChanged: (index) {
            setState(() => _currentIndex = index);
          },
          physics: const NeverScrollableScrollPhysics(), // Prevent accidental swipes
          children: _tabs.map((t) => t.page).toList(),
        ),
        floatingActionButton: _currentIndex == 1 || _currentIndex == 2 ? null : FloatingActionButton.extended(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (context) => const DisposalGuideSheet(),
            );
          },
          label: const Text('Need Help?', style: TextStyle(fontWeight: FontWeight.bold)),
          icon: const Icon(Icons.help_outline_rounded),
          backgroundColor: AppColors.accentYellow,
          foregroundColor: Colors.white,
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(_tabs.length, (index) {
                  final tab = _tabs[index];
                  final selected = _currentIndex == index;
                  return InkWell(
                    onTap: () => _onTabTapped(index),
                    borderRadius: BorderRadius.circular(16),
                    splashColor: AppColors.primaryGreen.withOpacity(0.1),
                    highlightColor: Colors.transparent,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primaryGreen.withOpacity(0.12)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedScale(
                            scale: selected ? 1.2 : 1.0,
                            duration: const Duration(milliseconds: 300),
                            child: Icon(
                              tab.icon,
                              size: 26,
                              color: selected
                                  ? AppColors.primaryGreen
                                  : AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tab.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                              color: selected
                                  ? AppColors.primaryGreen
                                  : AppColors.textMuted,
                            ),
                          ),
                          if (selected)
                            Container(
                              margin: const EdgeInsets.only(top: 4),
                              height: 3,
                              width: 12,
                              decoration: BoxDecoration(
                                color: AppColors.primaryGreen,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem {
  const _TabItem({required this.label, required this.icon, required this.page});
  final String label;
  final IconData icon;
  final Widget page;
}
