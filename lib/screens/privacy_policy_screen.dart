import 'package:flutter/material.dart';

import '../config/app_sizes.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const routeName = '/privacy';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Policy'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(
            'Hygiene Hero Privacy Policy',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Last updated: 2025\n\n'
            'Hygiene Hero ("we") collects and uses your data to provide municipal waste management services.\n\n'
            '1. Data we collect: account details (name, email, phone), location when you report garbage or request pickups, photos you upload for reports, and usage data to improve the app.\n\n'
            '2. How we use it: to create and manage your account, process reports and pickup requests, assign drivers, send notifications about your requests, and improve our services.\n\n'
            '3. Sharing: we share report and location data with municipal staff and assigned drivers only as needed to fulfill services. We do not sell your personal data.\n\n'
            '4. Security: we use Firebase and industry-standard practices to protect your data.\n\n'
            '5. Your rights: you can request access, correction, or deletion of your data by contacting municipal support.\n\n'
            '6. Contact: support@hygienehero.gov for privacy questions.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}
