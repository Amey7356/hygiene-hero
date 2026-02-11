import 'package:flutter/material.dart';

/// Responsive dimension utilities for different screen sizes and orientations.
/// 
/// Provides breakpoints and adaptive sizing for:
/// - Small phones (< 360dp width)
/// - Regular phones (360-600dp width)
/// - Tablets (> 600dp width)
abstract class AppDimens {
  // Breakpoints
  static const double smallPhoneMaxWidth = 360;
  static const double tabletMinWidth = 600;

  // Base spacing (16dp)
  static const double basePadding = 16.0;
  static const double baseMargin = 16.0;

  // Responsive padding
  static EdgeInsets screenPadding(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < smallPhoneMaxWidth) {
      return const EdgeInsets.all(12.0); // Smaller padding for small phones
    } else if (width >= tabletMinWidth) {
      return const EdgeInsets.all(24.0); // Larger padding for tablets
    }
    return const EdgeInsets.all(16.0); // Standard padding
  }

  // Responsive grid columns
  static int gridCrossAxisCount(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < smallPhoneMaxWidth) {
      return 2; // 2 columns on small phones
    } else if (width >= tabletMinWidth) {
      return 3; // 3+ columns on tablets
    }
    return 2; // 2 columns on regular phones
  }

  // Responsive card aspect ratio - adjusted to show descriptions properly
  static double cardAspectRatio(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width >= tabletMinWidth) {
      return 1.15; // Wider cards on tablets
    }
    // Increased aspect ratio to ensure subtitle is visible
    return 0.95; // Taller cards to fit icon + title + subtitle
  }

  // Responsive text scale
  static double textScaleFactor(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < smallPhoneMaxWidth) {
      return 0.9; // Slightly smaller text on small phones
    } else if (width >= tabletMinWidth) {
      return 1.1; // Larger text on tablets
    }
    return 1.0; // Standard text size
  }

  // Responsive hero height
  static double heroHeight(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;
    if (width >= tabletMinWidth) {
      return 300; // Taller on tablets
    } else if (height < 600) {
      return 200; // Shorter on small screens
    }
    return 250; // Standard height
  }

  // Minimum touch target (accessibility)
  static const double minTouchTarget = 48.0;
  
  // Maximum content width (for readability on large screens)
  static const double maxContentWidth = 1200.0;
}

