import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:avira_aviations/core/constants/app_strings.dart';
import 'package:avira_aviations/features/authentication/data/providers/auth_repository_provider.dart';
import 'package:avira_aviations/features/authentication/data/repositories/auth_repository.dart';
import 'package:avira_aviations/features/suppliers/data/providers/favorite_suppliers_provider.dart';
import 'package:avira_aviations/features/suppliers/data/providers/repository_provider.dart';
import 'package:avira_aviations/features/notifications/data/providers/notification_provider.dart';
import 'package:avira_aviations/features/profile/data/providers/profile_provider.dart';

/// True while user is in a password-recovery session (deep link from reset email).
class _PasswordRecoveryNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void update(bool value) => state = value;
}

final isPasswordRecoveryProvider =
    NotifierProvider<_PasswordRecoveryNotifier, bool>(
      _PasswordRecoveryNotifier.new,
    );

/// Provider to monitor auth state changes for cross-tab synchronization
/// This ensures that when a user logs out in one tab, all other tabs are notified
final authStateMonitorProvider = Provider<void>((ref) {
  final authSubscription = Supabase.instance.client.auth.onAuthStateChange
      .listen((data) {
        if (data.event == AuthChangeEvent.passwordRecovery) {
          ref.read(isPasswordRecoveryProvider.notifier).update(true);
        } else if (data.event == AuthChangeEvent.userUpdated ||
            data.event == AuthChangeEvent.signedOut) {
          ref.read(isPasswordRecoveryProvider.notifier).update(false);
        }
      });

  ref.onDispose(() => authSubscription.cancel());
});

/// Validates the current session and automatically signs out if invalid
final sessionValidationProvider = FutureProvider<bool>((ref) async {
  final repository = ref.read(authRepositoryProvider);
  final session = repository.currentSession;

  // No session to validate
  if (session == null) return false;

  // Validate the session
  final isValid = await repository.validateSession();

  // If session is invalid, sign out the user
  if (!isValid) {
    await repository.signOut();
    return false;
  }

  return true;
});

/// Provider for the current authentication state (User session)
final authStateProvider = StreamProvider<User?>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return repository.onAuthStateChange.map((event) => event.session?.user);
});

/// Provider for checking if the user is authenticated
final isAuthenticatedProvider = Provider<bool>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.value != null;
});

/// Provider to track the initial loading state of authentication.
/// If true, the app is still waiting for the first auth state from Supabase.
final isAuthLoadingProvider = Provider<bool>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.isLoading;
});

/// Provider for the AuthNotifier
final authNotifierProvider = AsyncNotifierProvider<AuthNotifier, void>(() {
  return AuthNotifier();
});

class AuthNotifier extends AsyncNotifier<void> {
  // No late field — read the repository per-call so a provider error during
  // build() never leaves _repository uninitialized and causes LateInitializationError.
  AuthRepository get _repository => ref.read(authRepositoryProvider);

  @override
  FutureOr<void> build() {}

  Future<void> signIn({required String email, required String password}) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await _repository.signIn(email: email, password: password);
      final user = _repository.currentUser;
      if (user != null) {
        // Refuse unconfirmed accounts. Without this, anyone could sign up with
        // a stranger's email and start placing fuel orders against it before
        // the rightful owner ever clicked the verification link.
        if (user.emailConfirmedAt == null) {
          await _repository.signOut();
          throw Exception(
            'Please verify your email before signing in. '
            'Check your inbox for the confirmation link.',
          );
        }
        // Role validation — reject non-pilot accounts immediately after sign-in.
        final role = await _repository.fetchUserRole(user.id);
        if (role != 'pilot') {
          await _repository.signOut();
          throw Exception(AppStrings.accessDenied);
        }
      }
    });
  }

  Future<void> signUp({
    required String email,
    required String password,
    String? fullName,
    String? phone,
    String? companyName,
    String? role,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _repository.signUp(
        email: email,
        password: password,
        fullName: fullName,
        phone: phone,
        companyName: companyName,
        role: role ?? 'pilot',
      ),
    );
  }

  Future<void> signOut() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.signOut());
    // Invalidate every provider that holds user-scoped state. Anything reading
    // an authenticated identity must be discarded so the next user does not
    // inherit the previous user's cache. Realtime channels are torn down inside
    // the repository.signOut() so streams won't leak across boundaries.
    ref.invalidate(notificationsProvider);
    ref.invalidate(favoriteSuppliersProvider);
    ref.invalidate(pilotProfileProvider);
    ref.invalidate(recentOrdersProvider);
    ref.invalidate(ordersStreamProvider);
  }

  Future<void> resetPassword(String email) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.resetPassword(email));
  }
}
