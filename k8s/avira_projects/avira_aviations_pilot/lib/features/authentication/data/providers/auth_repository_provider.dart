import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avira_aviations/features/authentication/data/repositories/auth_repository.dart';
import 'package:avira_aviations/features/authentication/data/repositories/supabase_auth_repository.dart';

/// Provider for the authentication repository
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return SupabaseAuthRepository();
});
