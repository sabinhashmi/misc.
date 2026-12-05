import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';

/// Centralized error handling service for the application
class ErrorHandler {
  static void handleError(
    Object error,
    StackTrace stackTrace, {
    String? context,
  }) {
    // Log error in debug mode
    if (kDebugMode) {
      debugPrint('Error in ${context ?? 'Unknown context'}: $error');
      debugPrint('Stack trace: $stackTrace');
    }

    // In production, you would send this to a crash reporting service
    // like Firebase Crashlytics, Sentry, etc.
  }

  static void showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  static void showSuccessSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
