import 'package:flutter/material.dart';

import '../config/app_colors.dart';
import '../config/app_sizes.dart';
import '../config/dimens.dart';
import '../widgets/animated_card.dart';
import '../widgets/feature_card.dart';
import '../widgets/how_it_works_carousel.dart';
import '../widgets/primary_button.dart';
import 'login_screen.dart';
import 'register_screen.dart';
import 'citizen_shell_screen.dart';

// TODO: Ensure the user’s image files are copied into assets/images/... with the correct filenames.

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  static const routeName = '/landing';

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  @override
  Widget build(BuildContext context) {
    final padding = AppDimens.screenPadding(context);
    final media = MediaQuery.of(context);
    final heroHeight = media.size.height * 0.28;

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/backgrounds/background.png',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(
              color: Colors.white.withOpacity(0.88),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.only(
                left: padding.horizontal,
                right: padding.horizontal,
                top: AppSpacing.lg,
                bottom: AppSpacing.xxl + media.padding.bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hygiene Hero',
                              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Smart waste management for a cleaner, greener city.',
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      SizedBox(
                        height: 110,
                        width: 110,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          child: Image.asset(
                            'assets/images/gifs/Animation - 1709904923660.gif',
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                    ),
                    elevation: 6,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Report issues, track fleets, and celebrate every cleanup.',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Powered by citizens, drivers, and admin teams working together.',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  GridView.count(
                    shrinkWrap: true,
                    crossAxisCount: AppDimens.gridCrossAxisCount(context),
                    mainAxisSpacing: AppSpacing.md,
                    crossAxisSpacing: AppSpacing.md,
                    childAspectRatio: AppDimens.cardAspectRatio(context),
                    physics: const NeverScrollableScrollPhysics(),
                    children: const [
                      AnimatedCard(
                        delay: Duration(milliseconds: 150),
                        child: FeatureCard(
                          icon: Icons.camera_alt_outlined,
                          title: 'Report Easily',
                          description: 'Snap a photo and submit waste reports in seconds',
                        ),
                      ),
                      AnimatedCard(
                        delay: Duration(milliseconds: 200),
                        child: FeatureCard(
                          icon: Icons.local_shipping_outlined,
                          title: 'Track Fleets',
                          description: 'See where municipal trucks are headed live.',
                        ),
                      ),
                      AnimatedCard(
                        delay: Duration(milliseconds: 250),
                        child: FeatureCard(
                          icon: Icons.volunteer_activism_outlined,
                          title: 'Community Rewards',
                          description: 'Earn badges for keeping your ward clean.',
                        ),
                      ),
                      AnimatedCard(
                        delay: Duration(milliseconds: 300),
                        child: FeatureCard(
                          icon: Icons.auto_awesome,
                          title: 'AI Insights',
                          description: 'Auto-classification helps prioritize pickups.',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const HowItWorksCarousel(),
                  const SizedBox(height: AppSpacing.xl),
                  Card(
                    color: AppColors.primaryGreen.withOpacity(0.1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          PrimaryButton(
                            label: 'Get Started',
                            icon: Icons.arrow_forward_rounded,
                            semanticLabel: 'Get started button - navigate to registration',
                            onPressed: () {
                              Navigator.of(context).pushReplacementNamed(
                                RegisterScreen.routeName,
                              );
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.of(context).pushReplacementNamed(
                                LoginScreen.routeName,
                              );
                            },
                            icon: const Icon(Icons.login_rounded),
                            label: const Text('Sign In'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
                              side: BorderSide(
                                color: AppColors.primaryGreen,
                                width: 2,
                              ),
                              foregroundColor: AppColors.primaryGreen,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          TextButton(
                            onPressed: () {
                              Navigator.of(context).pushReplacementNamed(
                                CitizenShellScreen.routeName,
                              );
                            },
                            child: Text(
                              'Continue as Guest',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Image.asset(
                          'assets/images/icons/Question.png',
                          width: 42,
                          height: 42,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Need help?',
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Learn how Hygiene Hero keeps your neighborhood spotless.',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('FAQ coming soon.')),
                            );
                          },
                          child: const Text('Learn more'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
