import 'package:flutter/material.dart';

import '../config/app_colors.dart';
import '../config/app_sizes.dart';
import '../config/dimens.dart';

/// Feature card widget for landing page showcasing app benefits.
/// 
/// Features:
/// - Icon, title, and description
/// - Entrance animation support
/// - Consistent styling with app theme
/// - Accessibility support
/// - Responsive text sizing
class FeatureCard extends StatelessWidget {
  const FeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.delay = Duration.zero,
  });

  final IconData icon;
  final String title;
  final String description;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shadowColor: AppColors.primaryGreen.withOpacity(0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.lg * AppDimens.textScaleFactor(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(AppSpacing.md * AppDimens.textScaleFactor(context)),
              decoration: BoxDecoration(
                color: AppColors.primaryGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(
                icon,
                color: AppColors.primaryGreen,
                size: 32 * AppDimens.textScaleFactor(context),
                semanticLabel: '$title icon',
              ),
            ),
            SizedBox(height: AppSpacing.md * AppDimens.textScaleFactor(context)),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    fontSize: 16 * AppDimens.textScaleFactor(context),
                  ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: AppSpacing.xs),
            Expanded(
              child: Text(
                description,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 13 * AppDimens.textScaleFactor(context),
                    ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                softWrap: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
