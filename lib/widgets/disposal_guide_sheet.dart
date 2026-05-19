import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_colors.dart';
import '../config/app_sizes.dart';

class DisposalGuideSheet extends StatelessWidget {
  final String? category;

  const DisposalGuideSheet({super.key, this.category});

  @override
  Widget build(BuildContext context) {
    final Map<String, Map<String, dynamic>> disposalTips = {
      'Glass': {
        'tips': [
          'Wrap broken glass in several layers of newspaper.',
          'Place glass in a separate cardboard box and label it "GLASS".',
          'This prevents injuries to waste handlers and stray animals.',
        ],
        'video': 'https://www.youtube.com/watch?v=kY6T8uX0Wig',
      },
      'Wet Waste': {
        'tips': [
          'Drain excess water before disposing to avoid leakage.',
          'Keep spoiled food separate to prevent animals from eating it.',
          'Consider composting organic waste at home if possible.',
        ],
        'video': 'https://www.youtube.com/watch?v=vVEn7O-1t_o',
      },
      'Medical': {
        'tips': [
          'Never mix medical waste with regular garbage.',
          'Dispose of masks and gloves in a separate bag.',
          'Safely cap all used needles or place them in a hard plastic container.',
        ],
        'video': 'https://www.youtube.com/watch?v=0_uFz9y-h2U',
      },
      'Plastic': {
        'tips': [
          'Wash and dry plastic containers before disposal.',
          'Flatten plastic bottles to save space in the truck.',
          'Remove caps and store them separately if recycling.',
        ],
        'video': 'https://www.youtube.com/watch?v=0C3L6lA5f6c',
      },
    };

    final selectedTip = disposalTips[category] ??
        {
          'tips': [
            'Separate waste at source to help the municipal workers.',
            'Keep sharp objects separate and clearly labeled.',
            'Do not throw hazardous materials into regular waste bins.',
          ],
          'video': 'https://www.youtube.com/watch?v=vVEn7O-1t_o',
        };

    final tips = selectedTip['tips'] as List<String>;
    final videoUrl = selectedTip['video'] as String;

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      builder: (context, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: ListView(
          controller: scrollController,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: AppColors.borderLight,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                const Icon(Icons.shield_rounded, color: AppColors.primaryGreen, size: 28),
                const SizedBox(width: 12),
                Text(
                  'Safe Disposal Guide',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'For: ${category ?? 'General Waste'}',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryGreen,
                  ),
            ),
            const SizedBox(height: 12),
            ...tips.map((tip) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check_circle_outline, size: 20, color: AppColors.primaryGreen),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          tip,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: AppColors.textSecondary,
                                height: 1.5,
                              ),
                        ),
                      ),
                    ],
                  ),
                )),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryGreen.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const Row(
                    children: [
                      Icon(Icons.play_circle_fill, color: AppColors.primaryGreen),
                      SizedBox(width: 8),
                      Text(
                        'Watch Tutorial',
                        style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryGreen),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text('Learn the correct way to dispose of waste through a quick video.'),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () async {
                        final uri = Uri.parse(videoUrl);
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(uri, mode: LaunchMode.externalApplication);
                        }
                      },
                      child: const Text('Open Video Tutorial'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
