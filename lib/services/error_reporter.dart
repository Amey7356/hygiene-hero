import 'package:flutter/foundation.dart';

/// Central place for uncaught errors. Replace with Crashlytics/Sentry in production.
abstract class ErrorReporter {
  static void recordError(Object error, StackTrace? stackTrace) {
    debugPrint('Unhandled error: $error');
    if (stackTrace != null) debugPrint('Stack trace: $stackTrace');
    // In production: FirebaseCrashlytics.instance.recordError(error, stackTrace);
  }
}
