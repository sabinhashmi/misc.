import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/widgets.dart';

import 'package:avira_aviations_suppliers/features/auth/login_screen.dart';
import 'package:avira_aviations_suppliers/features/auth/signup_screen.dart';
import 'package:avira_aviations_suppliers/features/auth/hq_signup_screen.dart';
import 'package:avira_aviations_suppliers/features/dashboard/dashboard_screen.dart';
import 'package:avira_aviations_suppliers/features/orders/orders_screen.dart';
import 'package:avira_aviations_suppliers/features/analytics/analytics_screen.dart';
import 'package:avira_aviations_suppliers/features/airports/airports_screen.dart';
import 'package:avira_aviations_suppliers/features/notifications/notifications_screen.dart';
import 'package:avira_aviations_suppliers/features/settings/settings_screen.dart';
import 'package:avira_aviations_suppliers/features/shell/app_shell.dart';
import 'package:avira_aviations_suppliers/shared/providers/app_providers.dart';

// ---------------------------------------------------------------------------
// Router provider
// ---------------------------------------------------------------------------

final appRouterProvider = Provider<GoRouter>((ref) {
  final notifier = _RouterNotifier(ref);

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: notifier,
    redirect: (BuildContext context, GoRouterState state) {
      final isLoading = ref.read(isAuthLoadingProvider);
      if (isLoading) return null;

      final isAuthenticated = ref.read(isAuthenticatedProvider);
      final path = state.uri.path;

      const publicPaths = ['/login', '/signup', '/signup/hq'];
      final isOnPublicRoute = publicPaths.contains(path);

      if (!isAuthenticated && !isOnPublicRoute) {
        return '/login';
      }

      if (isAuthenticated && isOnPublicRoute) {
        return '/dashboard';
      }

      return null;
    },
    routes: [
      // ── Public routes ─────────────────────────────────────────────────────
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/signup/hq',
        builder: (context, state) => const HQSignupScreen(),
      ),

      // ── Authenticated shell ───────────────────────────────────────────────
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(currentRoute: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(
            path: '/orders',
            builder: (context, state) => const OrdersScreen(),
          ),
          // Order detail is shown in a drawer within /orders.
          // Deep-link to /orders/:id redirects to /orders.
          GoRoute(path: '/orders/:id', redirect: (_, _) => '/orders'),
          GoRoute(
            path: '/analytics',
            builder: (context, state) => const AnalyticsScreen(),
          ),
          GoRoute(
            path: '/airports',
            builder: (context, state) => const AirportsScreen(),
          ),
          GoRoute(
            path: '/notifications',
            builder: (context, state) => const NotificationsScreen(),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
    ],
  );
});

// ---------------------------------------------------------------------------
// Internal: bridges Riverpod auth state to GoRouter refreshListenable
// ---------------------------------------------------------------------------

class _RouterNotifier extends ChangeNotifier {
  _RouterNotifier(Ref ref) {
    ref.listen<bool>(isAuthenticatedProvider, (_, _) => notifyListeners());
  }
}
