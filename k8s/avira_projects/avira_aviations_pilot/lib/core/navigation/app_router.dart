import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avira_aviations/core/constants/app_strings.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/core/navigation/app_shell.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';
import 'package:avira_aviations/features/home/presentation/screens/home_screen.dart';
import 'package:avira_aviations/features/fuel_request/presentation/screens/fuel_request_details_screen.dart';
import 'package:avira_aviations/features/fuel_request/presentation/screens/fuel_payment_screen.dart';
import 'package:avira_aviations/features/fuel_request/presentation/screens/payment_awaiting_screen.dart';
import 'package:avira_aviations/features/splash/presentation/screens/splash_screen.dart';
import 'package:avira_aviations/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:avira_aviations/features/authentication/presentation/screens/login_screen.dart';
import 'package:avira_aviations/features/authentication/presentation/screens/signup_screen.dart';
import 'package:avira_aviations/features/authentication/presentation/screens/terms_and_conditions_screen.dart';
import 'package:avira_aviations/features/authentication/presentation/screens/reset_password_screen.dart';
import 'package:avira_aviations/features/authentication/presentation/screens/set_password_screen.dart';
import 'package:avira_aviations/features/profile/presentation/screens/profile_screen.dart';
import 'package:avira_aviations/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:avira_aviations/features/profile/presentation/screens/delete_account_screen.dart';
import 'package:avira_aviations/features/suppliers/presentation/screens/airport_list_view.dart';
import 'package:avira_aviations/features/suppliers/presentation/screens/airport_map_view.dart';
import 'package:avira_aviations/features/suppliers/presentation/screens/supplier_list_screen.dart';
import 'package:avira_aviations/features/suppliers/data/models/supplier.dart';
import 'package:avira_aviations/features/suppliers/data/models/airport.dart';
import 'package:avira_aviations/features/fuel_request/presentation/screens/fuel_request_sent_screen.dart';
import 'package:avira_aviations/features/suppliers/presentation/screens/supplier_profile_screen.dart';
import 'package:avira_aviations/features/orders/presentation/screens/order_detail_screen.dart';
import 'package:avira_aviations/features/orders/presentation/screens/orders_screen.dart';
import 'package:avira_aviations/features/profile/presentation/screens/about_us_page.dart';
import 'package:avira_aviations/features/profile/presentation/screens/faq_page.dart';
import 'package:avira_aviations/features/profile/presentation/screens/contact_us_screen.dart';
import 'package:avira_aviations/features/profile/presentation/screens/privacy_page.dart';
import 'package:avira_aviations/features/profile/presentation/screens/change_password_screen.dart';
import 'package:avira_aviations/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:avira_aviations/features/orders/presentation/screens/analytics_screen.dart';
import 'package:avira_aviations/features/orders/presentation/screens/order_status_result_screen.dart';
import 'package:avira_aviations/features/orders/presentation/screens/order_tracking_screen.dart';
import 'package:avira_aviations/features/authentication/presentation/providers/auth_provider.dart';

/// Global key for accessing the router from anywhere in the app
final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

/// ChangeNotifier that triggers GoRouter to re-evaluate redirects on auth changes.
class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

/// Page transition type for custom transitions
enum PageTransitionType { slideRight, slideLeft, fade }

/// Custom page builder with slide transitions (250ms easeOutCubic)
CustomTransitionPage<T> _buildTransitionPage<T>({
  required Widget child,
  required GoRouterState state,
  PageTransitionType type = PageTransitionType.fade,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 250),
    reverseTransitionDuration: const Duration(milliseconds: 250),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curvedAnimation = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeOutCubic,
      );

      switch (type) {
        case PageTransitionType.slideRight:
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).animate(curvedAnimation),
            child: child,
          );
        case PageTransitionType.slideLeft:
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(-1.0, 0.0),
              end: Offset.zero,
            ).animate(curvedAnimation),
            child: child,
          );
        case PageTransitionType.fade:
          return FadeTransition(opacity: curvedAnimation, child: child);
      }
    },
  );
}

/// Helper for push transitions (slide right)
CustomTransitionPage<T> slideRightPage<T>({
  required Widget child,
  required GoRouterState state,
}) {
  return _buildTransitionPage<T>(
    child: child,
    state: state,
    type: PageTransitionType.slideRight,
  );
}

/// Helper for tab transitions (fade)
CustomTransitionPage<T> fadePage<T>({
  required Widget child,
  required GoRouterState state,
}) {
  return _buildTransitionPage<T>(
    child: child,
    state: state,
    type: PageTransitionType.fade,
  );
}

/// Provider for the app router configuration
final appRouterProvider = Provider<GoRouter>((ref) {
  final notifier = _RouterRefreshNotifier();
  ref.onDispose(notifier.dispose);

  ref.listen(authStateProvider, (_, _) => notifier.refresh());
  ref.listen(isPasswordRecoveryProvider, (_, _) => notifier.refresh());

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: NavigationConstants.splash,
    refreshListenable: notifier,
    routes: <RouteBase>[
      // Authentication and onboarding routes (no shell)
      GoRoute(
        path: NavigationConstants.splash,
        pageBuilder: (context, state) =>
            fadePage(state: state, child: const SplashScreen()),
      ),

      GoRoute(
        path: NavigationConstants.onboarding,
        pageBuilder: (context, state) =>
            fadePage(state: state, child: const OnboardingScreen()),
      ),

      GoRoute(
        path: NavigationConstants.login,
        pageBuilder: (context, state) =>
            fadePage(state: state, child: const LoginScreen()),
      ),

      GoRoute(
        path: NavigationConstants.signup,
        pageBuilder: (context, state) =>
            fadePage(state: state, child: const SignupScreen()),
      ),

      GoRoute(
        path: NavigationConstants.resetPassword,
        pageBuilder: (context, state) =>
            fadePage(state: state, child: const ResetPasswordScreen()),
      ),

      GoRoute(
        path: NavigationConstants.setPassword,
        pageBuilder: (context, state) =>
            fadePage(state: state, child: const SetPasswordScreen()),
      ),

      GoRoute(
        path: NavigationConstants.termsAndConditions,
        pageBuilder: (context, state) =>
            fadePage(state: state, child: const TermsAndConditionsScreen()),
      ),

      // Main app shell with nested navigation
      ShellRoute(
        builder: (context, state, child) {
          return AppShell(child: child);
        },
        routes: [
          // Home tab routes
          GoRoute(
            path: NavigationConstants.home,
            pageBuilder: (context, state) =>
                fadePage(state: state, child: const HomeScreen()),

            routes: [
              GoRoute(
                path: 'request-fuel',
                pageBuilder: (context, state) {
                  final args = state.extra as Map<String, dynamic>?;
                  if (args == null ||
                      args['airport'] == null ||
                      args['supplier'] == null) {
                    return fadePage(state: state, child: const HomeScreen());
                  }
                  return fadePage(
                    state: state,
                    child: FuelRequestDetailsScreen(
                      airport: args['airport'] as Airport,
                      supplier: args['supplier'] as Supplier,
                    ),
                  );
                },
              ),

              GoRoute(
                path: 'request-fuel-payment',
                pageBuilder: (context, state) {
                  final args = state.extra as Map<String, dynamic>?;
                  if (args == null) {
                    return fadePage(state: state, child: const HomeScreen());
                  }
                  return fadePage(
                    state: state,
                    child: FuelPaymentScreen(
                      airport: args['airport'] as Airport,
                      supplier: args['supplier'] as Supplier,
                      quantity: args['quantity'] as String,
                      fuelType: args['fuelType'] as String,
                      requestedDate: args['requestedDate'] as String,
                      requestedTime: args['requestedTime'] as String,
                      terminal: args['terminal'] as String,
                      pilotNotes: args['pilotNotes'] as String? ?? '',
                      totalAmount: args['totalAmount'] as double,
                    ),
                  );
                },
              ),

              GoRoute(
                path: 'request-fuel-sent',
                pageBuilder: (context, state) {
                  final args = state.extra as Map<String, dynamic>?;
                  if (args == null) {
                    return fadePage(state: state, child: const HomeScreen());
                  }
                  return fadePage(
                    state: state,
                    child: FuelRequestSentScreen(
                      referenceCode: args['referenceCode'] as String? ?? '',
                      orderId: args['orderId'] as String,
                      supplierName: args['supplierName'] as String,
                      airportName: args['airportName'] as String,
                    ),
                  );
                },
              ),

              GoRoute(
                path: 'request-fuel-awaiting',
                pageBuilder: (context, state) {
                  final args = state.extra as Map<String, dynamic>?;
                  if (args == null) {
                    return fadePage(state: state, child: const HomeScreen());
                  }
                  return fadePage(
                    state: state,
                    child: PaymentAwaitingScreen(
                      orderId: args['orderId'] as String,
                      referenceCode: args['referenceCode'] as String?,
                      paymentUrl: args['paymentUrl'] as String,
                      supplierName: args['supplierName'] as String,
                      airportName: args['airportName'] as String,
                      airportCode: args['airportCode'] as String,
                    ),
                  );
                },
              ),
            ],
          ),

          // Airports tab routes
          GoRoute(
            path: NavigationConstants.airports,
            pageBuilder: (context, state) =>
                fadePage(state: state, child: const AirportListView()),

            routes: [
              GoRoute(
                path: 'list',
                pageBuilder: (context, state) {
                  final args = state.extra as Map<String, String>?;
                  final airportName =
                      args?['airportName'] ?? 'Selected Airport';
                  final airportCode = args?['airportCode'] ?? '---';

                  return fadePage(
                    state: state,
                    child: SupplierListScreen(
                      airportName: airportName,
                      airportCode: airportCode,
                    ),
                  );
                },
              ),

              GoRoute(
                path: 'map-view',
                pageBuilder: (context, state) {
                  return fadePage(state: state, child: const AirportMapView());
                },
              ),

              GoRoute(
                path: 'profile',
                pageBuilder: (context, state) {
                  final args = state.extra as Map<String, dynamic>?;
                  if (args == null ||
                      args['supplier'] == null ||
                      args['airport'] == null) {
                    return fadePage(
                      state: state,
                      child: const AirportListView(),
                    );
                  }
                  return fadePage(
                    state: state,
                    child: SupplierProfileScreen(
                      supplier: args['supplier'] as Supplier,
                      airport: args['airport'] as Airport,
                    ),
                  );
                },
              ),
            ],
          ),

          // Orders tab routes
          GoRoute(
            path: NavigationConstants.orders,
            pageBuilder: (context, state) =>
                fadePage(state: state, child: const OrdersScreen()),

            routes: [
              GoRoute(
                path: 'result',
                pageBuilder: (context, state) {
                  final args = state.extra as Map<String, dynamic>?;
                  return fadePage(
                    state: state,
                    child: OrderStatusResultScreen(
                      status: args?['status'] as String? ?? 'accepted',
                      supplierName: args?['supplierName'] as String?,
                      orderId: args?['orderId'] as String?,
                    ),
                  );
                },
              ),

              GoRoute(
                path: 'detail',
                pageBuilder: (context, state) {
                  final args = state.extra as Map<String, dynamic>?;
                  final orderId = args?['orderId'] as String? ?? 'UNKNOWN';
                  return fadePage(
                    state: state,
                    child: OrderDetailScreen(orderId: orderId),
                  );
                },
              ),

              GoRoute(
                path: 'track',
                pageBuilder: (context, state) {
                  final args = state.extra as Map<String, dynamic>?;
                  final orderId = args?['orderId'] as String? ?? 'UNKNOWN';
                  return fadePage(
                    state: state,
                    child: OrderTrackingScreen(orderId: orderId),
                  );
                },
              ),
            ],
          ),

          // Notifications route
          GoRoute(
            path: NavigationConstants.notifications,
            pageBuilder: (context, state) =>
                fadePage(state: state, child: const NotificationsScreen()),
          ),

          // Profile tab routes
          GoRoute(
            path: NavigationConstants.profile,
            pageBuilder: (context, state) =>
                fadePage(state: state, child: const ProfileScreen()),

            routes: [
              GoRoute(
                path: 'edit',
                pageBuilder: (context, state) =>
                    fadePage(state: state, child: const EditProfilePage()),
              ),

              GoRoute(
                path: 'delete-account',
                pageBuilder: (context, state) =>
                    fadePage(state: state, child: const DeleteAccountPage()),
              ),

              GoRoute(
                path: 'change-password',
                pageBuilder: (context, state) =>
                    fadePage(state: state, child: const ChangePasswordScreen()),
              ),

              GoRoute(
                path: 'privacy',
                pageBuilder: (context, state) =>
                    fadePage(state: state, child: const PrivacyPage()),
              ),

              GoRoute(
                path: 'faq',
                pageBuilder: (context, state) =>
                    fadePage(state: state, child: const FaqPage()),
              ),

              GoRoute(
                path: 'contact',
                pageBuilder: (context, state) =>
                    fadePage(state: state, child: const ContactUsScreen()),
              ),

              GoRoute(
                path: 'about',
                pageBuilder: (context, state) =>
                    fadePage(state: state, child: const AboutUsPage()),
              ),

              GoRoute(
                path: 'analytics',
                pageBuilder: (context, state) =>
                    fadePage(state: state, child: const AnalyticsScreen()),
              ),
            ],
          ),
        ],
      ),
    ],

    // Global error handling
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const AviAppBar(title: AppStrings.pageNotFound),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: AppColors.error),
              const SizedBox(height: AppSpacing.md),
              Text(
                AppStrings.pageNotFoundBody,
                style: AppTextStyles.body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton.primary(
                text: AppStrings.goHome,
                onPressed: () => context.go(NavigationConstants.home),
              ),
            ],
          ),
        ),
      ),
    ),

    // Redirect logic for authentication
    redirect: (context, state) {
      final path = state.uri.path;

      // Splash always handles its own redirect — never intercept it.
      if (path == NavigationConstants.splash) return null;

      final isLoading = ref.read(isAuthLoadingProvider);
      if (isLoading) return null; // Wait for auth to load before redirecting

      // Deep-link guard: the only way to legitimately land on /set-password
      // is by receiving a Supabase passwordRecovery event (deep link from a
      // reset email). Any other entry to that path — direct typing, malicious
      // link, share-sheet — is bounced to /login. set_password_screen.dart
      // adds a second-layer check before performing any password mutation.
      final isPasswordRecovery = ref.read(isPasswordRecoveryProvider);
      if (path == NavigationConstants.setPassword && !isPasswordRecovery) {
        return NavigationConstants.login;
      }
      // Password recovery takes priority — user must set new password first.
      if (isPasswordRecovery && path != NavigationConstants.setPassword) {
        return NavigationConstants.setPassword;
      }

      final isAuth = ref.read(isAuthenticatedProvider);

      // Unauthenticated user hitting any authenticated route.
      const authRoutes = [
        NavigationConstants.home,
        NavigationConstants.airports,
        NavigationConstants.orders,
        NavigationConstants.notifications,
        NavigationConstants.profile,
      ];
      if (!isAuth && authRoutes.any((r) => path.startsWith(r))) {
        return NavigationConstants.login;
      }

      // Authenticated user hitting unauthenticated-only screens.
      // setPassword is excluded — recovery session is still "authenticated".
      const unauthOnlyRoutes = [
        NavigationConstants.login,
        NavigationConstants.signup,
        NavigationConstants.resetPassword,
        NavigationConstants.onboarding,
      ];
      if (isAuth && !isPasswordRecovery && unauthOnlyRoutes.contains(path)) {
        return NavigationConstants.home;
      }

      return null;
    },
  );
});
