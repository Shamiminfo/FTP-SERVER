import 'package:flutter/material.dart';

class AppColors {
  // Primary Colors — deeper, professional blue
  static const Color primary = Color(0xFF1565C0);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFFE3F2FD);
  static const Color onPrimaryContainer = Color(0xFF0D47A1);

  // Secondary Colors
  static const Color secondary = Color(0xFF5A5D72);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color secondaryContainer = Color(0xFFDEE1F9);
  static const Color onSecondaryContainer = Color(0xFF171B2C);

  // Tertiary Colors
  static const Color tertiary = Color(0xFF765A7A);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color tertiaryContainer = Color(0xFFFDD7FC);
  static const Color onTertiaryContainer = Color(0xFF2D1230);

  // Error Colors
  static const Color error = Color(0xFFC62828);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF410002);

  // Surface Colors (Light) — clean, high contrast
  static const Color surface = Color(0xFFFFFFFF);
  static const Color onSurface = Color(0xFF1A1A2E);
  static const Color surfaceVariant = Color(0xFFF0F2F5);
  static const Color onSurfaceVariant = Color(0xFF4A4A5A);
  static const Color outline = Color(0xFF8A8A9A);
  static const Color outlineVariant = Color(0xFFDDDDE8);

  // Surface Colors (Dark)
  static const Color surfaceDark = Color(0xFF1E2130);
  static const Color onSurfaceDark = Color(0xFFECECF4);
  static const Color surfaceVariantDark = Color(0xFF2A2D40);
  static const Color onSurfaceVariantDark = Color(0xFFADADC0);
  static const Color outlineDark = Color(0xFF5A5A70);
  static const Color outlineVariantDark = Color(0xFF3A3A50);

  // Background Colors — slightly tinted for depth
  static const Color background = Color(0xFFF4F5FA);
  static const Color onBackground = Color(0xFF1A1A2E);
  static const Color backgroundDark = Color(0xFF13151F);
  static const Color onBackgroundDark = Color(0xFFECECF4);

  // Shadow Colors
  static const Color shadow = Color(0xFF000000);
  static const Color shadowDark = Color(0xFF000000);

  // Success Colors
  static const Color success = Color(0xFF2E7D32);
  static const Color onSuccess = Color(0xFFFFFFFF);
  static const Color successContainer = Color(0xFFE8F5E9);
  static const Color onSuccessContainer = Color(0xFF1B5E20);

  // Warning Colors
  static const Color warning = Color(0xFFF57C00);
  static const Color onWarning = Color(0xFFFFFFFF);
  static const Color warningContainer = Color(0xFFFFF3E0);
  static const Color onWarningContainer = Color(0xFFE65100);

  // Info Colors
  static const Color info = Color(0xFF1565C0);
  static const Color onInfo = Color(0xFFFFFFFF);
  static const Color infoContainer = Color(0xFFE3F2FD);
  static const Color onInfoContainer = Color(0xFF0D47A1);

  // Gradient Colors
  static const List<Color> primaryGradient = [
    Color(0xFF1565C0),
    Color(0xFF1976D2),
  ];

  static const List<Color> successGradient = [
    Color(0xFF2E7D32),
    Color(0xFF43A047),
  ];

  static const List<Color> errorGradient = [
    Color(0xFFC62828),
    Color(0xFFE53935),
  ];

  // QR Code Colors
  static const Color qrBackground = Color(0xFFFFFFFF);
  static const Color qrForeground = Color(0xFF000000);
  static const Color qrBackgroundDark = Color(0xFF1E2130);
  static const Color qrForegroundDark = Color(0xFFFFFFFF);

  // Status Colors
  static const Color statusRunning = Color(0xFF2E7D32);
  static const Color statusStopped = Color(0xFF757575);
  static const Color statusError = Color(0xFFC62828);
  static const Color statusWarning = Color(0xFFF57C00);

  // Network Status Colors
  static const Color wifiConnected = Color(0xFF2E7D32);
  static const Color wifiDisconnected = Color(0xFF757575);
  static const Color hotspotActive = Color(0xFF1565C0);

  // Transfer Status Colors
  static const Color transferUpload = Color(0xFF1565C0);
  static const Color transferDownload = Color(0xFF2E7D32);
  static const Color transferPaused = Color(0xFFF57C00);
  static const Color transferError = Color(0xFFC62828);

  // Card Colors
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color cardBackgroundDark = Color(0xFF1E2130);
  static const Color cardBorder = Color(0xFFE0E2EE);
  static const Color cardBorderDark = Color(0xFF3A3D52);

  // Button Colors
  static const Color buttonPrimary = Color(0xFF1565C0);
  static const Color buttonSecondary = Color(0xFF5A5D72);
  static const Color buttonSuccess = Color(0xFF2E7D32);
  static const Color buttonError = Color(0xFFC62828);
  static const Color buttonWarning = Color(0xFFF57C00);

  // Text Colors
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF4A4A5A);
  static const Color textTertiary = Color(0xFF7A7A8A);
  static const Color textDisabled = Color(0xFFB0B0C0);
  static const Color textPrimaryDark = Color(0xFFECECF4);
  static const Color textSecondaryDark = Color(0xFFADADC0);
  static const Color textTertiaryDark = Color(0xFF7A7A90);
  static const Color textDisabledDark = Color(0xFF5A5A72);

  // Overlay Colors
  static const Color overlay = Color(0x80000000);
  static const Color overlayLight = Color(0x40000000);
  static const Color overlayDark = Color(0xCC000000);

  // Divider Colors
  static const Color divider = Color(0xFFE0E2EE);
  static const Color dividerDark = Color(0xFF3A3D52);

  // Focus Colors
  static const Color focus = Color(0xFF1565C0);
  static const Color focusRing = Color(0x1A1565C0);

  // Hover Colors
  static const Color hover = Color(0x0A000000);
  static const Color hoverDark = Color(0x0AFFFFFF);

  // Pressed Colors
  static const Color pressed = Color(0x14000000);
  static const Color pressedDark = Color(0x14FFFFFF);

  // Selection Colors
  static const Color selection = Color(0x1A1565C0);
  static const Color selectionDark = Color(0x1A1976D2);

  // Ripple Colors
  static const Color ripple = Color(0x1A000000);
  static const Color rippleDark = Color(0x1AFFFFFF);

  // Splash Colors
  static const Color splash = Color(0x1A1565C0);
  static const Color splashDark = Color(0x1A1976D2);

  // Highlight Colors
  static const Color highlight = Color(0x1A1565C0);
  static const Color highlightDark = Color(0x1A1976D2);

  // Disabled Colors
  static const Color disabled = Color(0xFFB0B0C0);
  static const Color disabledDark = Color(0xFF5A5A72);
  static const Color disabledContainer = Color(0xFFF0F0F8);
  static const Color disabledContainerDark = Color(0xFF2A2A3A);

  // Helper method to get color based on brightness
  static Color getSurfaceColor(Brightness brightness) {
    return brightness == Brightness.light ? surface : surfaceDark;
  }

  static Color getOnSurfaceColor(Brightness brightness) {
    return brightness == Brightness.light ? onSurface : onSurfaceDark;
  }

  static Color getSurfaceVariantColor(Brightness brightness) {
    return brightness == Brightness.light ? surfaceVariant : surfaceVariantDark;
  }

  static Color getOnSurfaceVariantColor(Brightness brightness) {
    return brightness == Brightness.light
        ? onSurfaceVariant
        : onSurfaceVariantDark;
  }

  static Color getTextPrimaryColor(Brightness brightness) {
    return brightness == Brightness.light ? textPrimary : textPrimaryDark;
  }

  static Color getTextSecondaryColor(Brightness brightness) {
    return brightness == Brightness.light ? textSecondary : textSecondaryDark;
  }

  static Color getTextTertiaryColor(Brightness brightness) {
    return brightness == Brightness.light ? textTertiary : textTertiaryDark;
  }

  static Color getDividerColor(Brightness brightness) {
    return brightness == Brightness.light ? divider : dividerDark;
  }

  static Color getCardBackgroundColor(Brightness brightness) {
    return brightness == Brightness.light ? cardBackground : cardBackgroundDark;
  }

  static Color getCardBorderColor(Brightness brightness) {
    return brightness == Brightness.light ? cardBorder : cardBorderDark;
  }

  static Color getQRBackgroundColor(Brightness brightness) {
    return brightness == Brightness.light ? qrBackground : qrBackgroundDark;
  }

  static Color getQRForegroundColor(Brightness brightness) {
    return brightness == Brightness.light ? qrForeground : qrForegroundDark;
  }
}
