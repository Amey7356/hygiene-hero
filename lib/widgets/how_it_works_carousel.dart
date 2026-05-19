import 'package:flutter/material.dart';

import '../config/app_sizes.dart';

// TODO: Ensure the user’s screenshot files are copied into assets/images/landing/ with the correct filenames.

class HowItWorksCarousel extends StatefulWidget {
  const HowItWorksCarousel({super.key});

  @override
  State<HowItWorksCarousel> createState() => _HowItWorksCarouselState();
}

class _HowItWorksCarouselState extends State<HowItWorksCarousel> {
  final _controller = PageController(viewportFraction: 0.88);
  int _page = 0;

  final _items = const [
    (
      'assets/images/landing/Screenshot 2024-03-08 182716.png',
      'File a report in seconds with AI suggestions.',
    ),
    (
      'assets/images/landing/Screenshot 2024-03-08 182956.png',
      'Track municipal trucks in real time.',
    ),
    (
      'assets/images/landing/Screenshot 2024-03-08 183011.png',
      'Earn rewards by keeping your ward clean.',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'How it works',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            Text(
              '${_page + 1}/${_items.length}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 220,
          child: PageView.builder(
            controller: _controller,
            onPageChanged: (value) => setState(() => _page = value),
            itemCount: _items.length,
            itemBuilder: (context, index) {
              final item = _items[index];
              return AnimatedPadding(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                padding: EdgeInsets.only(
                  right: index == _items.length - 1 ? 0 : AppSpacing.md,
                  top: index == _page ? 0 : 12,
                  bottom: index == _page ? 0 : 12,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        item.$1,
                        fit: BoxFit.cover,
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withOpacity(0.0),
                                Colors.black.withOpacity(0.7),
                              ],
                            ),
                          ),
                          child: Text(
                            item.$2,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}









