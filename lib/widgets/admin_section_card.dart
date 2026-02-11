import 'package:flutter/material.dart';

import '../config/app_colors.dart';
import '../config/app_sizes.dart';

/// Simple helper card used across the admin dashboard sections to keep
/// layout and spacing consistent.
class AdminSectionCard extends StatelessWidget {
  const AdminSectionCard({
    super.key,
    required this.title,
    required this.icon,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      elevation: 1.5,
      shadowColor: AppColors.primaryGreen.withOpacity(0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: ListTile(
        leading: CircleAvatar(
          radius: 20,
          backgroundColor: AppColors.primaryGreen.withOpacity(0.12),
          child: Icon(
            icon,
            color: AppColors.primaryGreen,
            size: 22,
          ),
        ),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle!,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              )
            : null,
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }
}


