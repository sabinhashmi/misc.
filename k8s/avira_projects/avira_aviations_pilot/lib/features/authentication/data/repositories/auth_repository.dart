import 'package:supabase_flutter/supabase_flutter.dart';

/// Abstract interface for authentication operations
abstract class AuthRepository {
  /// Stream of authentication state changes
  Stream<AuthState> get onAuthStateChange;

  /// Current authenticated user
  User? get currentUser;

  /// Current session token
  Session? get currentSession;

  /// Sign in with email and password
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  });

  /// Sign up with email and password
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    String? fullName,
    String? phone,
    String? companyName,
    String? role,
  });

  /// Sign out the current user
  Future<void> signOut();

  /// Send password reset email
  Future<void> resetPassword(String email);

  /// Fetch the role string for the given user ID from the profiles table.
  Future<String?> fetchUserRole(String userId);

  /// Validates the current session - checks if it's valid and not expired
  /// Returns true if session is valid, false otherwise
  Future<bool> validateSession();
}
