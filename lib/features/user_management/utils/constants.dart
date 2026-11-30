/// Constants for user management feature
class UserManagementConstants {
  // Default paths
  static const String defaultAdminPath = '/storage/emulated/0';
  static const String defaultGuestPath = '/storage/emulated/0/Downloads';
  static const String defaultReadonlyPath = '/storage/emulated/0/Documents';

  // Default limits
  static const int defaultAdminMaxConnections = 10;
  static const int defaultGuestMaxConnections = 2;
  static const int defaultReadonlyMaxConnections = 3;

  static const int defaultAdminMaxFileSize = 1000; // MB
  static const int defaultGuestMaxFileSize = 100; // MB
  static const int defaultReadonlyMaxFileSize = 50; // MB

  // Animation durations
  static const Duration fabAnimationDuration = Duration(milliseconds: 500);
  static const Duration snackbarDuration = Duration(seconds: 3);

  // UI constants
  static const double cardBorderRadius = 12.0;
  static const double cardElevation = 1.0;
  static const double selectedCardElevation = 4.0;
  static const double cardBorderWidth = 1.0;
  static const double selectedCardBorderWidth = 2.0;

  // Validation limits
  static const int minUsernameLength = 3;
  static const int maxUsernameLength = 20;
  static const int minPasswordLength = 6;
  static const int maxPasswordLength = 50;
  static const int minRoleNameLength = 2;
  static const int maxRoleNameLength = 30;
  static const int minDescriptionLength = 5;
  static const int maxDescriptionLength = 200;
  static const int minPriority = 1;
  static const int maxPriority = 100;
  static const int minMaxConnections = 1;
  static const int maxMaxConnections = 100;
  static const int minMaxFileSize = 1;
  static const int maxMaxFileSize = 10000;
}
