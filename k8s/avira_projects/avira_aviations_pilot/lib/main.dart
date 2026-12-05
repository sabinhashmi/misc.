import 'package:flutter/material.dart';
import 'package:avira_aviations/core/constants/app_strings.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/core/navigation/app_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:avira_aviations/features/authentication/presentation/providers/auth_provider.dart';
import 'dart:developer' as developer;

void main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase directly (avoids singleton pattern issues)
  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
    developer.log(
      'main: Supabase credentials missing. '
      'Run with --dart-define-from-file=.env or '
      '--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...',
    );
  }

  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);

  ErrorWidget.builder = (FlutterErrorDetails details) {
    developer.log(
      'Caught error in Flutter framework: ${details.exception}',
      error: details.exception,
      stackTrace: details.stack,
    );
    return const Material(
      child: Center(
        child: Text(
          AppStrings.genericError,
          style: TextStyle(color: AppColors.error),
        ),
      ),
    );
  };
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        // Monitor auth state for cross-tab synchronization
        ref.watch(authStateMonitorProvider);

        final router = ref.watch(appRouterProvider);
        return MaterialApp.router(
          title: 'Avira Aviation',
          theme: AppTheme.lightTheme,
          debugShowCheckedModeBanner: false,
          routerConfig: router,
        );
      },
    );
  }
}
