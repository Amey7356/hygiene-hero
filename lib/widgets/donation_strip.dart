import 'package:flutter/material.dart';

import '../config/app_colors.dart';
import '../config/app_sizes.dart';

// TODO: Ensure the user’s image files are copied into assets/images/donation/ with the correct filenames.

class DonationStrip extends StatelessWidget {
  const DonationStrip({super.key});

  static final _items = [
    (
      'assets/images/donation/donation-img.png',
      'Neighborhood drives keep alleys spotless.',
    ),
    (
      'assets/images/donation/donation1.png',
      'Equip drivers with better tools.',
    ),
    (
      'assets/images/donation/donation2.png',
      'Empower communities to recycle more.',
    ),
    (
      'assets/images/donation/donation3.png',
      'Celebrate eco-champions every week.',
    ),
    (
      'assets/images/icons/BookClipart.png',
      'Learn how to reduce waste at home.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Community Impact',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 160,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemBuilder: (context, index) {
              final item = _items[index];
              return Container(
                width: 240,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Image.asset(
                          item.$1,
                          fit: BoxFit.cover,
                          width: double.infinity,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Text(
                          item.$2,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
            separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
            itemCount: _items.length,
          ),
        ),
      ],
    );
  }
}


