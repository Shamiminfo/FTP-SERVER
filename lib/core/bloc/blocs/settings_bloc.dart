import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import '../events/settings_events.dart';
import '../states/settings_states.dart';
import '../../providers/theme_provider.dart';
import '../../providers/language_provider.dart';
import '../../services/ftp_settings_service.dart';

/// BLoC for managing settings-related operations
class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final ThemeProvider _themeProvider;
  final LanguageProvider _languageProvider;
  final FtpSettingsService _ftpSettingsService;

  SettingsBloc(
    this._themeProvider,
    this._languageProvider,
    this._ftpSettingsService,
  ) : super(const SettingsInitial()) {
    // Register event handlers
    on<LoadSettings>(_onLoadSettings);
    on<ChangeThemeMode>(_onChangeThemeMode);
    on<ToggleTheme>(_onToggleTheme);
    on<ChangeLanguage>(_onChangeLanguage);
    on<UpdateFtpSettings>(_onUpdateFtpSettings);
    on<ResetSettings>(_onResetSettings);
    on<ExportSettings>(_onExportSettings);
    on<ImportSettings>(_onImportSettings);
  }

  /// Handle loading settings
  Future<void> _onLoadSettings(
    LoadSettings event,
    Emitter<SettingsState> emit,
  ) async {
    emit(const SettingsLoading());
    try {
      // Load theme mode
      final themeMode = _themeProvider.themeMode;

      // Load language
      final locale = _languageProvider.locale;

      // Load FTP settings
      final ftpSettings = await _ftpSettingsService.getSettings();

      emit(
        SettingsLoaded(
          themeMode: themeMode,
          locale: locale,
          ftpSettings: ftpSettings,
        ),
      );
    } catch (e) {
      emit(SettingsError('Failed to load settings: ${e.toString()}'));
    }
  }

  /// Handle changing theme mode
  Future<void> _onChangeThemeMode(
    ChangeThemeMode event,
    Emitter<SettingsState> emit,
  ) async {
    emit(const SettingsLoading());
    try {
      await _themeProvider.setThemeMode(event.themeMode);
      emit(ThemeModeChanged(event.themeMode));
    } catch (e) {
      emit(SettingsError('Failed to change theme mode: ${e.toString()}'));
    }
  }

  /// Handle toggling theme
  Future<void> _onToggleTheme(
    ToggleTheme event,
    Emitter<SettingsState> emit,
  ) async {
    emit(const SettingsLoading());
    try {
      _themeProvider.toggleTheme();
      emit(ThemeModeChanged(_themeProvider.themeMode));
    } catch (e) {
      emit(SettingsError('Failed to toggle theme: ${e.toString()}'));
    }
  }

  /// Handle changing language
  Future<void> _onChangeLanguage(
    ChangeLanguage event,
    Emitter<SettingsState> emit,
  ) async {
    emit(const SettingsLoading());
    try {
      await _languageProvider.setLanguage(event.locale.languageCode);
      emit(LanguageChanged(event.locale));
    } catch (e) {
      emit(SettingsError('Failed to change language: ${e.toString()}'));
    }
  }

  /// Handle updating FTP settings
  Future<void> _onUpdateFtpSettings(
    UpdateFtpSettings event,
    Emitter<SettingsState> emit,
  ) async {
    emit(const SettingsLoading());
    try {
      await _ftpSettingsService.updateSettingsFromMap(event.settings);
      emit(FtpSettingsUpdated(event.settings));
    } catch (e) {
      emit(SettingsError('Failed to update FTP settings: ${e.toString()}'));
    }
  }

  /// Handle resetting settings to default
  Future<void> _onResetSettings(
    ResetSettings event,
    Emitter<SettingsState> emit,
  ) async {
    emit(const SettingsLoading());
    try {
      // Reset theme to system default
      await _themeProvider.setThemeMode(ThemeMode.system);

      // Reset language to English
      await _languageProvider.setLanguage('en');

      // Reset FTP settings to default
      await _ftpSettingsService.resetToDefault();

      emit(const SettingsReset());

      // Reload settings after reset
      add(const LoadSettings());
    } catch (e) {
      emit(SettingsError('Failed to reset settings: ${e.toString()}'));
    }
  }

  /// Handle exporting settings
  Future<void> _onExportSettings(
    ExportSettings event,
    Emitter<SettingsState> emit,
  ) async {
    emit(const SettingsLoading());
    try {
      // TODO: Implement actual export functionality
      // For now, just emit success with a placeholder path
      emit(
        SettingsExported(
          'settings_export_${DateTime.now().millisecondsSinceEpoch}.json',
        ),
      );
    } catch (e) {
      emit(SettingsError('Failed to export settings: ${e.toString()}'));
    }
  }

  /// Handle importing settings
  Future<void> _onImportSettings(
    ImportSettings event,
    Emitter<SettingsState> emit,
  ) async {
    emit(const SettingsLoading());
    try {
      // Import theme mode
      if (event.settings.containsKey('themeMode')) {
        final themeModeIndex = event.settings['themeMode'] as int;
        final themeMode = ThemeMode.values[themeModeIndex];
        await _themeProvider.setThemeMode(themeMode);
      }

      // Import language
      if (event.settings.containsKey('locale')) {
        final localeCode = event.settings['locale'] as String;
        final locale = Locale(localeCode);
        await _languageProvider.setLanguage(locale.languageCode);
      }

      // Import FTP settings
      if (event.settings.containsKey('ftpSettings')) {
        final ftpSettings =
            event.settings['ftpSettings'] as Map<String, dynamic>;
        await _ftpSettingsService.updateSettingsFromMap(ftpSettings);
      }

      emit(SettingsImported(event.settings));

      // Reload settings after import
      add(const LoadSettings());
    } catch (e) {
      emit(SettingsError('Failed to import settings: ${e.toString()}'));
    }
  }
}
