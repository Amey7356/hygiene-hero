import 'dart:async';

import 'package:flutter/material.dart';

import 'app.dart';
import 'services/firebase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await runZonedGuarded<Future<void>>(
    () async {
      // Initialize Firebase with timeout to prevent hanging
      try {
        await FirebaseService.initialize()
            .timeout(const Duration(seconds: 10), onTimeout: () {
          debugPrint('Firebase initialization timed out. App will continue without Firebase.');
        });
      } catch (e, stackTrace) {
        debugPrint('Firebase initialization error: $e');
        debugPrint('Stack trace: $stackTrace');
        // Continue anyway - app will work but auth features won't function
      }
      runApp(const HygieneHeroApp());
    },
    (error, stackTrace) {
      // TODO(devops): Forward these uncaught errors to Crashlytics or Sentry.
      debugPrint('Unhandled error: $error');
      debugPrint('Stack trace: $stackTrace');
    },
  );
}
