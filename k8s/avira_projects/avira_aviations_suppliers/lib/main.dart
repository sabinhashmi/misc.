import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:avira_aviations_suppliers/design_system/index.dart';
import 'package:avira_aviations_suppliers/router/app_router.dart';
import 'package:avira_aviations_suppliers/shared/providers/app_providers.dart';

/// Credential resolution: --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
/// Local dev: flutter run --dart-define-from-file=.env
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
    developer.log(
      'main: Supabase credentials missing. '
      'Run with --dart-define-from-file=.env or '
      '--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...',
    );
  }

  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
    // PKCE is the recommended flow for browser-based apps; it also works on
    // mobile and is required for the password-recovery deep link flow.
    authOptions: const FlutterAuthClientOptions(
      authFlowType: AuthFlowType.pkce,
      autoRefreshToken: true,
    ),
  );

  runApp(const ProviderScope(child: AviraSupplierApp()));
}

class AviraSupplierApp extends ConsumerWidget {
  const AviraSupplierApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Monitor auth state for cross-tab synchronization
    ref.watch(authStateMonitorProvider);

    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'Avira Fuel Platform',
      theme: lightTheme,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
