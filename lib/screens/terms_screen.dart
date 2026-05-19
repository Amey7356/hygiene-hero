import 'package:flutter/material.dart';

import '../config/app_sizes.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  static const routeName = '/terms';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Terms of Service'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(
            'Hygiene Hero Terms of Service',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Last updated: 2025\n\n'
            'By using Hygiene Hero you agree to these terms.\n\n'
            '1. Service: The app provides a platform to report garbage, request special pickups, and track municipal waste management. Services are subject to municipal availability and policies.\n\n'
            '2. Account: You must provide accurate information and keep your credentials secure. You are responsible for activity under your account.\n\n'
            '3. Acceptable use: Do not submit false reports, abuse the system, or use the app for illegal purposes. We may suspend or terminate accounts for violations.\n\n'
            '4. Reports and photos: You grant the municipality a license to use submitted content for processing requests and improving services.\n\n'
            '5. Limitation: The app is provided "as is." We are not liable for service delays, data loss, or indirect damages beyond what the law requires.\n\n'
            '6. Changes: We may update these terms; continued use after changes means acceptance.\n\n'
            '7. Contact: support@hygienehero.gov for questions.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}
