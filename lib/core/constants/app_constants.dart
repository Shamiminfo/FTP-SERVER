class AppConstants {
  // App Info
  static const String appName = 'FTP Server';
  static const String appVersion = '1.0.0';

  // FTP Server Defaults
  static const int defaultPort = 2121;
  static const String defaultSharePath = '/storage/emulated/0/Download';

  // Network
  static const int connectionTimeout = 30000; // 30 seconds
  static const int readTimeout = 60000; // 60 seconds

  // UI Constants
  static const double borderRadius = 16.0;
  static const double cardElevation = 4.0;
  static const double buttonHeight = 56.0;
  static const double iconSize = 24.0;
  static const double largeIconSize = 32.0;

  // Animation Durations
  static const Duration shortAnimation = Duration(milliseconds: 200);
  static const Duration mediumAnimation = Duration(milliseconds: 300);
  static const Duration longAnimation = Duration(milliseconds: 500);

  // Storage Keys
  static const String keyLanguage = 'language';
  static const String keyTheme = 'theme';
  static const String keyFtpPort = 'ftp_port';
  static const String keyFtpUsername = 'ftp_username';
  static const String keyFtpPassword = 'ftp_password';
  static const String keyFtpReadOnly = 'ftp_read_only';
  static const String keyFtpAutoStart = 'ftp_auto_start';
  static const String keySharePath = 'share_path';

  // Supported Languages
  static const List<String> supportedLanguages = ['en', 'bn'];

  // Theme Modes
  static const String themeSystem = 'system';
  static const String themeLight = 'light';
  static const String themeDark = 'dark';
}
