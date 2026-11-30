import 'package:flutter/material.dart';
import '../bloc/blocs/settings_bloc.dart';
import '../bloc/events/settings_events.dart';
import '../bloc/states/settings_states.dart';
import 'base_viewmodel.dart';

/// ViewModel for Settings functionality
class SettingsViewModel extends BaseViewModel {
  final SettingsBloc _settingsBloc;

  ThemeMode _themeMode = ThemeMode.system;
  Locale _locale = const Locale('en');
  Map<String, dynamic> _ftpSettings = {};

  SettingsViewModel(this._settingsBloc) {
    // Listen to BLoC state changes
    _settingsBloc.stream.listen(_handleStateChange);
  }

  /// Get current theme mode
  ThemeMode get themeMode => _themeMode;

  /// Get current locale
  Locale get locale => _locale;

  /// Get FTP settings
  Map<String, dynamic> get ftpSettings => Map.unmodifiable(_ftpSettings);

  /// Check if dark mode is enabled
  bool get isDarkMode {
    if (_themeMode == ThemeMode.system) {
      return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
          Brightness.dark;
    }
    return _themeMode == ThemeMode.dark;
  }

  /// Handle BLoC state changes
  void _handleStateChange(SettingsState state) {
    if (state is SettingsLoading) {
      setLoading(true);
      clearMessages();
    } else if (state is SettingsLoaded) {
      setLoading(false);
      _themeMode = state.themeMode;
      _locale = state.locale;
      _ftpSettings = state.ftpSettings;
      notifyListeners();
    } else if (state is ThemeModeChanged) {
      setLoading(false);
      _themeMode = state.themeMode;
      setSuccessMessage('Theme updated successfully');
      notifyListeners();
    } else if (state is LanguageChanged) {
      setLoading(false);
      _locale = state.locale;
      setSuccessMessage('Language updated successfully');
      notifyListeners();
    } else if (state is FtpSettingsUpdated) {
      setLoading(false);
      _ftpSettings = state.settings;
      setSuccessMessage('FTP settings updated successfully');
      notifyListeners();
    } else if (state is SettingsReset) {
      setLoading(false);
      setSuccessMessage('Settings reset to default successfully');
    } else if (state is SettingsExported) {
      setLoading(false);
      setSuccessMessage(
        'Settings exported successfully to ${state.exportPath}',
      );
    } else if (state is SettingsImported) {
      setLoading(false);
      setSuccessMessage('Settings imported successfully');
    } else if (state is SettingsError) {
      setLoading(false);
      setError(state.message);
    }
  }

  /// Load all settings
  void loadSettings() {
    _settingsBloc.add(const LoadSettings());
  }

  /// Change theme mode
  void changeThemeMode(ThemeMode themeMode) {
    _settingsBloc.add(ChangeThemeMode(themeMode));
  }

  /// Toggle theme
  void toggleTheme() {
    _settingsBloc.add(const ToggleTheme());
  }

  /// Change language
  void changeLanguage(Locale locale) {
    _settingsBloc.add(ChangeLanguage(locale));
  }

  /// Update FTP settings
  void updateFtpSettings(Map<String, dynamic> settings) {
    _settingsBloc.add(UpdateFtpSettings(settings));
  }

  /// Reset settings to default
  void resetSettings() {
    _settingsBloc.add(const ResetSettings());
  }

  /// Export settings
  void exportSettings() {
    _settingsBloc.add(const ExportSettings());
  }

  /// Import settings
  void importSettings(Map<String, dynamic> settings) {
    _settingsBloc.add(ImportSettings(settings));
  }

  /// Get theme mode display name
  String getThemeModeDisplayName() {
    switch (_themeMode) {
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
      case ThemeMode.system:
        return 'System';
    }
  }

  /// Get language display name
  String getLanguageDisplayName() {
    switch (_locale.languageCode) {
      case 'en':
        return 'English';
      case 'bn':
        return 'বাংলা';
      default:
        return 'English';
    }
  }

  /// Get FTP setting value
  dynamic getFtpSetting(String key, {dynamic defaultValue}) {
    return _ftpSettings[key] ?? defaultValue;
  }

  /// Set FTP setting value
  void setFtpSetting(String key, dynamic value) {
    _ftpSettings[key] = value;
    updateFtpSettings(_ftpSettings);
  }
}
