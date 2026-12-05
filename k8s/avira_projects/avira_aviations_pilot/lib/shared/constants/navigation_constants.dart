/// Navigation route constants for the Avira Aviations app
/// Centralized location for all navigation paths to ensure consistency
class NavigationConstants {
  // Private constructor to prevent instantiation
  NavigationConstants._();

  // ============================================================================
  // Authentication & Onboarding Routes
  // ============================================================================
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String resetPassword = '/reset-password';
  static const String setPassword = '/set-password';
  static const String termsAndConditions = '/terms-and-conditions';

  // ============================================================================
  // Main App Routes (with bottom navigation)
  // ============================================================================
  static const String home = '/app/home';
  static const String airports = '/app/airports';
  static const String orders = '/app/orders';
  static const String trackOrder = '/app/orders/track';
  static const String orderDetail = '/app/orders/detail';
  static const String settings = '/app/settings';
  static const String notifications = '/app/notifications';
  static const String profile = '/app/profile';

  // ============================================================================
  // Home Sub-Routes
  // ============================================================================
  static const String requestFuel = '/app/home/request-fuel';
  static const String requestFuelPayment = '/app/home/request-fuel-payment';
  static const String requestFuelSent = '/app/home/request-fuel-sent';
  static const String requestFuelAwaiting = '/app/home/request-fuel-awaiting';

  // ============================================================================
  // Airport & Supplier Sub-Routes
  // ============================================================================
  static const String airportsList = '/app/airports/list';
  static const String airportsMapView = '/app/airports/map-view';
  static const String supplierProfile = '/app/airports/profile';

  // ============================================================================
  // Profile Sub-Routes
  // ============================================================================
  static const String editProfile = '/app/profile/edit';
  static const String deleteAccount = '/app/profile/delete-account';
  static const String changePassword = '/app/profile/change-password';
  static const String faq = '/app/profile/faq';
  static const String privacy = '/app/profile/privacy';
  static const String about = '/app/profile/about';
  static const String contactUs = '/app/profile/contact';
  static const String analytics = '/app/profile/analytics';
}
