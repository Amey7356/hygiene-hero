import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../config/app_colors.dart';
import '../config/app_sizes.dart';
import '../config/dimens.dart';
import '../services/firebase_service.dart';
import '../widgets/animated_card.dart';
import '../widgets/donation_strip.dart';
import '../widgets/rounded_card.dart';
import '../widgets/disposal_guide_sheet.dart';
import 'login_screen.dart';
import 'map_screen.dart';
import 'report_garbage_screen.dart';
import 'special_pickup_screen.dart';
import 'track_requests_screen.dart';
import 'citizen_shell_screen.dart';
import 'contact_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  static const routeName = '/home';

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String get _timeGreeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  void _showDisposalHelp(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const DisposalGuideSheet(),
    );
  }

  Future<void> _onRefresh() async {
    setState(() {});
    await Future.delayed(const Duration(milliseconds: 800));
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<User?>();
    final shellScope = CitizenShellScope.maybeOf(context);

    final actionItems = [
      _ActionData(
        title: 'Report Garbage',
        subtitle: 'Snap & Report',
        icon: Icons.camera_alt_rounded,
        color: AppColors.primaryGreen,
        onTap: () => Navigator.of(context).pushNamed(ReportGarbageScreen.routeName),
      ),
      _ActionData(
        title: 'Special Pickup',
        subtitle: 'Events & More',
        icon: Icons.local_shipping_rounded,
        color: AppColors.accentBlue,
        onTap: () => Navigator.of(context).pushNamed(SpecialPickupScreen.routeName),
      ),
      _ActionData(
        title: 'Live Truck Map',
        subtitle: 'Track in Realtime',
        icon: Icons.map_rounded,
        color: AppColors.accentOrange,
        onTap: () {
          if (shellScope != null) {
            shellScope.onTabTapped(1);
          } else {
            Navigator.of(context).pushNamed(MapScreen.routeName);
          }
        },
      ),
      _ActionData(
        title: 'Track Status',
        subtitle: 'View Progress',
        icon: Icons.list_alt_rounded,
        color: AppColors.accentYellow,
        onTap: () {
          if (shellScope != null) {
            shellScope.onTabTapped(2);
          } else {
            Navigator.of(context).pushNamed(TrackRequestsScreen.routeName);
          }
        },
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        color: AppColors.primaryGreen,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // Custom Header with Gradient
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 60, 24, 32),
                decoration: const BoxDecoration(
                  gradient: AppColors.darkGradient,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(40),
                    bottomRight: Radius.circular(40),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _timeGreeting,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.7),
                                fontWeight: FontWeight.w500,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${user?.displayName ?? 'Hero'} 👋',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 28,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.logout_rounded, color: Colors.white),
                            onPressed: () async {
                              await FirebaseAuth.instance.signOut();
                              if (context.mounted) Navigator.pushReplacementNamed(context, LoginScreen.routeName);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    // Stats / Status Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.white.withOpacity(0.1)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: const BoxDecoration(
                              color: AppColors.primaryGreen,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.check_circle_rounded, color: Colors.white, size: 24),
                          ),
                          const SizedBox(width: 16),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Community Goal',
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  'Kolhapur is 85% clean today!',
                                  style: TextStyle(color: Colors.white70, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Quick Actions Section
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 8),
              sliver: SliverToBoxAdapter(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Quick Actions',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                    TextButton(
                      onPressed: () {},
                      child: const Text('View All'),
                    ),
                  ],
                ),
              ),
            ),

            // Action Grid
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 0.95,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = actionItems[index];
                    return AnimatedCard(
                      delay: Duration(milliseconds: 100 * index),
                      onTap: item.onTap,
                      child: RoundedCard(
                        title: item.title,
                        subtitle: item.subtitle,
                        icon: item.icon,
                        color: item.color,
                      ),
                    );
                  },
                  childCount: actionItems.length,
                ),
              ),
            ),

            // Help & Guide Section
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Safe Disposal Help',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    AnimatedCard(
                      onTap: () => _showDisposalHelp(context),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: AppColors.accentYellow.withOpacity(0.2)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.accentYellow.withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.help_outline_rounded, color: AppColors.accentYellow, size: 28),
                            ),
                            const SizedBox(width: 20),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Disposal Guide',
                                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                                  ),
                                  Text(
                                    'Protect workers & animals with safe disposal.',
                                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    const DonationStrip(),
                    const SizedBox(height: 60),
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

class _ActionData {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  _ActionData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });
}
