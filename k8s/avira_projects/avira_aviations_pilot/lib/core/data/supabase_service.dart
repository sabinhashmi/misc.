import 'package:supabase_flutter/supabase_flutter.dart';

/// Utility functions for Supabase access.
/// Note: Supabase should be initialized directly in main.dart using
/// Supabase.initialize() for proper session isolation.
class SupabaseService {
  /// Direct access to Supabase client - assumes initialization in main.dart
  static SupabaseClient get client {
    try {
      return Supabase.instance.client;
    } catch (e) {
      throw StateError(
        'Supabase client accessed before initialization. '
        'Ensure Supabase.initialize() is called in main.dart with valid credentials.',
      );
    }
  }

  /// Validates that Supabase credentials are available
  static bool hasValidCredentials() {
    const url = String.fromEnvironment('SUPABASE_URL');
    const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
    return url.isNotEmpty && anonKey.isNotEmpty;
  }
}
