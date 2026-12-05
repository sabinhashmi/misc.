import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:avira_aviations/features/authentication/data/repositories/auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  // Use Supabase.instance.client directly (avoids singleton pattern)
  SupabaseClient get _client => Supabase.instance.client;

  @override
  Stream<AuthState> get onAuthStateChange => _client.auth.onAuthStateChange;

  @override
  User? get currentUser => _client.auth.currentUser;

  @override
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  @override
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    String? fullName,
    String? phone,
    String? companyName,
    String? role,
  }) async {
    return await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        if (fullName != null) 'full_name': fullName,
        if (phone != null) 'phone': phone,
        if (companyName != null) 'company_name': companyName,
        if (role != null) 'role': role,
      },
    );
  }

  @override
  Future<void> signOut() async {
    // Global scope revokes the refresh token server-side so other devices /
    // browser tabs cannot silently re-establish a session. Local-scope signOut
    // only clears the on-device session and leaves a refresh token live.
    await _client.auth.signOut(scope: SignOutScope.global);
    // Tear down any open Realtime channels so streams don't leak across
    // user boundaries on the next login.
    try {
      await _client.removeAllChannels();
    } catch (_) {
      // removeAllChannels may throw if no channels — safe to ignore.
    }
  }

  @override
  Future<void> resetPassword(String email) async {
    await _client.auth.resetPasswordForEmail(
      email,
      redirectTo: 'io.avira.aviations://set-password',
    );
  }

  @override
  Future<String?> fetchUserRole(String userId) async {
    final row = await _client
        .from('profiles')
        .select('role')
        .eq('id', userId)
        .single();
    return row['role'] as String?;
  }

  @override
  Session? get currentSession => _client.auth.currentSession;

  @override
  Future<bool> validateSession() async {
    final session = _client.auth.currentSession;
    if (session == null) return false;

    // Check if token is expired
    final expiresAtMillis = session.expiresAt;
    if (expiresAtMillis == null) return false;

    final expiresAt = DateTime.fromMillisecondsSinceEpoch(
      expiresAtMillis * 1000,
    );
    if (DateTime.now().isAfter(expiresAt)) {
      return false;
    }

    // Additional validation: make a simple authenticated request
    // If the session is invalid/revoked, this will fail
    try {
      await _client.from('profiles').select().limit(1);
      return true;
    } catch (e) {
      // If we get an auth error, the session is invalid
      if (e.toString().contains('JWT') || e.toString().contains('invalid')) {
        return false;
      }
      // Other errors (network, etc.) don't necessarily mean session is invalid
      return true;
    }
  }
}
