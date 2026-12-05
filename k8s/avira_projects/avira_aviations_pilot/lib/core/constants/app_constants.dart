/// Application-wide constants for consistent configuration
class AppConstants {
  // API Configuration
  static const String baseUrl = 'https://api.aviraaviation.com';
  static const String apiVersion = 'v1';
  static const Duration apiTimeout = Duration(seconds: 30);

  // Pagination
  static const int defaultPageSize = 20;
  static const int maxPageSize = 100;

  // Cache Configuration
  static const Duration cacheExpiry = Duration(hours: 1);
  static const int maxCacheSize = 50; // MB

  // Validation Constants
  static const int minPasswordLength = 8;
  static const int maxBioLength = 500;
  static const int maxReviewLength = 1000;

  // File Upload
  static const int maxImageSizeMB = 5;
  static const List<String> allowedImageFormats = [
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];

  // Business Logic
  static const double minOrderAmount = 100.0;
  static const double maxOrderAmount = 100000.0;
  static const int maxFavoriteSuppliers = 50;

  // UI Constants
  static const Duration animationDuration = Duration(milliseconds: 300);
  static const Duration debounceDelay = Duration(milliseconds: 500);
  static const int maxSearchSuggestions = 10;

  // Contact Information
  static const String supportEmail = 'support@aviraaviation.com';
  static const String contactEmail = 'contact@aviraaviation.com';
  static const String supportPhone = '(555) 123-4567';

  // App Store Links
  static const String appStoreUrl = 'https://apps.apple.com/app/avira-aviation';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.avira.aviation';

  // Social Media
  static const String websiteUrl = 'https://www.aviraaviation.com';
  static const String privacyPolicyUrl =
      'https://www.aviraaviation.com/privacy';
  static const String termsOfServiceUrl = 'https://www.aviraaviation.com/terms';
}
