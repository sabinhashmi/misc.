/// Centralised user-visible string constants.
///
/// Only static strings belong here — strings with runtime interpolation stay
/// in-place. Import this file instead of scattering literals across screens.
class AppStrings {
  AppStrings._();

  // ── Screen Titles ──────────────────────────────────────────────────────────
  static const String loginTitle = 'Sign In';
  static const String signupTitle = 'Create Account';
  static const String resetPasswordTitle = 'Reset Password';
  static const String profileTitle = 'Account';
  static const String ordersTitle = 'My Orders';
  static const String airportsTitle = 'Airports';
  static const String notificationsTitle = 'Notifications';
  static const String editProfileTitle = 'Edit Profile';
  static const String changePasswordTitle = 'Change Password';
  static const String deleteAccountTitle = 'Delete Account';
  static const String faqTitle = 'FAQ';
  static const String privacyTitle = 'Privacy Policy';
  static const String aboutTitle = 'About Avira';
  static const String termsTitle = 'Terms and Conditions';
  static const String pageNotFound = 'Page not found';

  // ── Button Labels ──────────────────────────────────────────────────────────
  static const String signIn = 'Sign In';
  static const String createAccount = 'Create Account';
  static const String logOut = 'Log Out';
  static const String cancel = 'Cancel';
  static const String save = 'Save';
  static const String back = 'Back';
  static const String goHome = 'Go Home';
  static const String sendInstructions = 'Send Instructions';
  static const String updatePassword = 'Update Password';
  static const String deleteAccount = 'Delete My Account';
  static const String deactivateInstead = 'Deactivate Instead';
  static const String requestFuel = 'Request Aviation Fuel';
  static const String instantBookingBadge = 'Instant Booking';

  // ── Auth ───────────────────────────────────────────────────────────────────
  static const String accessDenied =
      'Access denied. This account is not a pilot account.';
  static const String termsRequired = 'Please accept the Terms and Conditions';
  static const String accountCreated = 'Account created! Logging you in...';
  static const String resetCodeSent = 'Verification code sent to your email';
  static const String profileUpdated = 'Profile updated successfully';
  static const String passwordUpdated = 'Password updated successfully';
  static const String failedToSaveProfile =
      'Failed to save profile. Please try again.';
  static const String failedToUpdatePassword =
      'Failed to update password. Please try again.';
  static const String photoUploadComingSoon = 'Photo upload coming soon';
  static const String paymentMethodsComingSoon = 'Payment methods coming soon';
  static const String languageSettingsComingSoon =
      'Language settings coming soon';

  // ── Empty States ───────────────────────────────────────────────────────────
  static const String noOrders = 'No orders yet';
  static const String noActiveOrders = 'No active orders';
  static const String noPendingOrders = 'No pending orders';
  static const String noCompletedOrders = 'No completed orders';
  static const String noCancelledOrders = 'No cancelled orders';
  static const String noNotifications = 'No notifications yet';
  static const String noSuppliers = 'No suppliers available';
  static const String noAirports = 'No airports found';

  // ── Validation ─────────────────────────────────────────────────────────────
  static const String fieldRequired = 'Required';
  static const String passwordMinLength = 'Must be at least 8 characters';
  static const String passwordsMustMatch = 'Passwords do not match';
  static const String newPasswordMustDiffer =
      'New password must differ from current';

  // ── Generic ────────────────────────────────────────────────────────────────
  static const String genericError = 'Something went wrong!';

  // ── Page-Not-Found ─────────────────────────────────────────────────────────
  static const String pageNotFoundBody = 'This page does not exist.';

  // ── Logout Dialog ──────────────────────────────────────────────────────────
  static const String logOutDialogTitle = 'Log Out';
  static const String logOutDialogBody =
      'Are you sure you want to log out of your account?';
}
