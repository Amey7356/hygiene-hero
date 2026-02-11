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
import 'login_screen.dart';
import 'map_screen.dart';
import 'report_garbage_screen.dart';
import 'special_pickup_screen.dart';
import 'track_requests_screen.dart';
import 'contact_screen.dart';

// TODO: Ensure the user’s image files are copied into assets/images/... with the correct filenames.

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  static const routeName = '/home';

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  @override
  Widget build(BuildContext context) {
    final user = context.watch<User?>();
    final gridItems = _buildTiles(context);

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Clean app bar without banner
              SliverAppBar(
                floating: false,
                pinned: true,
                elevation: 0,
                backgroundColor: Colors.white,
                title: Text(
                  'Hygiene Hero',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                ),
                actions: [
                  IconButton(
                    tooltip: 'Notifications',
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Notification center coming soon.')),
                      );
                    },
                    icon: SizedBox(
                      width: 32,
                      height: 32,
                      child: Image.asset(
                        'assets/images/gifs/bell.gif',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Sign out',
                    icon: const Icon(Icons.logout_rounded),
                    onPressed: () async {
                      await FirebaseAuth.instance.signOut();
                      if (context.mounted) {
                        Navigator.of(context).pushNamedAndRemoveUntil(
                          LoginScreen.routeName,
                          (route) => false,
                        );
                      }
                    },
                  ),
                ],
              ),
              // Content
              SliverPadding(
                padding: AppDimens.screenPadding(context),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                        color: AppColors.primaryGreen.withOpacity(0.08),
                        image: DecorationImage(
                          image: const AssetImage('assets/images/backgrounds/bg-img.png'),
                          fit: BoxFit.cover,
                          opacity: 0.2,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Hello, ${user?.displayName ?? 'Citizen'} 👋',
                                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                            fontSize: 24 * AppDimens.textScaleFactor(context),
                                          ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Text(
                                      'Report faster, view live trucks, and celebrate spotless streets.',
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                            color: AppColors.textSecondary,
                                            fontSize: 14 * AppDimens.textScaleFactor(context),
                                          ),
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              SizedBox(
                                height: 80,
                                width: 80,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(AppRadius.lg),
                                  child: Image.asset(
                                    'assets/images/gifs/Animation - 1709905476551.gif',
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.xl),
                            child: AspectRatio(
                              aspectRatio: 4 / 3,
                              child: Image.asset(
                                'assets/images/landing/home-img.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ]),
                ),
              ),
              // Action tiles grid as separate sliver - responsive columns
              SliverPadding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppDimens.screenPadding(context).horizontal,
                ),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: AppDimens.gridCrossAxisCount(context),
                    mainAxisSpacing: AppSpacing.md,
                    crossAxisSpacing: AppSpacing.md,
                    childAspectRatio: 1.1, // Slightly wider to prevent overflow
                  ),
                  delegate: SliverChildListDelegate(gridItems),
                ),
              ),
              // Bottom content
              SliverPadding(
                padding: AppDimens.screenPadding(context),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    const SizedBox(height: AppSpacing.xxl),
                    const DonationStrip(),
                    const SizedBox(height: AppSpacing.xl),
                    // Tip section
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Text(
                        // TODO(ai): Hook up on-device waste classification model once ML team ships the TFLite bundle.
                        'Tip: Upload clear photos for faster AI waste classification.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 13 * AppDimens.textScaleFactor(context),
                            ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(
                      height: AppSpacing.xxl + MediaQuery.of(context).padding.bottom,
                    ),
                  ]),
                ),
              ),
            ],
            );
          },
        ),
      ),
    );
  }


  List<Widget> _buildTiles(BuildContext context) {
    return [
      AnimatedCard(
        delay: const Duration(milliseconds: 100),
        semanticLabel: 'Report Garbage action card',
        child: RoundedCard(
          title: 'Report Garbage',
          icon: Icons.delete_sweep_outlined,
          onTap: () {
            Navigator.of(context).pushNamed(ReportGarbageScreen.routeName);
          },
        ),
      ),
      AnimatedCard(
        delay: const Duration(milliseconds: 200),
        semanticLabel: 'Special Pickup action card',
        child: RoundedCard(
          title: 'Special Pickup',
          icon: Icons.cleaning_services_outlined,
          onTap: () {
            Navigator.of(context).pushNamed(SpecialPickupScreen.routeName);
          },
        ),
      ),
      AnimatedCard(
        delay: const Duration(milliseconds: 300),
        semanticLabel: 'Truck Live Map action card',
        child: RoundedCard(
          title: 'Live Map',
          icon: Icons.local_shipping_outlined,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MapScreen()),
            );
          },
        ),
      ),
      AnimatedCard(
        delay: const Duration(milliseconds: 400),
        semanticLabel: 'Track Requests action card',
        child: RoundedCard(
          title: 'Track Requests',
          icon: Icons.list_alt_rounded,
          onTap: () {
            Navigator.of(context).pushNamed(TrackRequestsScreen.routeName);
          },
        ),
      ),
      AnimatedCard(
        delay: const Duration(milliseconds: 500),
        semanticLabel: 'Contact action card',
        child: RoundedCard(
          title: 'Contact',
          icon: Icons.support_agent,
          onTap: () {
            Navigator.of(context).pushNamed(ContactScreen.routeName);
          },
        ),
      ),
      AnimatedCard(
        delay: const Duration(milliseconds: 600),
        semanticLabel: 'Profile action card',
        child: RoundedCard(
          title: 'Profile',
          icon: Icons.person_outline,
          onTap: () async {
            final profile = await FirebaseService.instance.currentUser?.reload().then(
                  (_) => FirebaseService.instance.currentUser,
                );
            if (!context.mounted) return;
            showDialog<void>(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('Profile'),
                content: Text(
                  'Name: ${profile?.displayName ?? 'Not set'}\nEmail: ${profile?.email ?? 'Not set'}',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ];
  }
}
