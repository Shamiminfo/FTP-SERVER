import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

/// Base class for all settings-related states
abstract class SettingsState extends Equatable {
  const SettingsState();

  @override
  List<Object?> get props => [];
}

/// Initial state when the app starts
class SettingsInitial extends SettingsState {
  const SettingsInitial();
}

/// Loading state when performing settings operations
class SettingsLoading extends SettingsState {
  const SettingsLoading();
}

/// State when settings are loaded
class SettingsLoaded extends SettingsState {
  final ThemeMode themeMode;
  final Locale locale;
  final Map<String, dynamic> ftpSettings;

  const SettingsLoaded({
    required this.themeMode,
    required this.locale,
    required this.ftpSettings,
  });

  @override
  List<Object?> get props => [themeMode, locale, ftpSettings];
}

/// State when theme mode is changed
class ThemeModeChanged extends SettingsState {
  final ThemeMode themeMode;

  const ThemeModeChanged(this.themeMode);

  @override
  List<Object?> get props => [themeMode];
}

/// State when language is changed
class LanguageChanged extends SettingsState {
  final Locale locale;

  const LanguageChanged(this.locale);

  @override
  List<Object?> get props => [locale];
}

/// State when FTP settings are updated
class FtpSettingsUpdated extends SettingsState {
  final Map<String, dynamic> settings;

  const FtpSettingsUpdated(this.settings);

  @override
  List<Object?> get props => [settings];
}

/// State when settings are reset to default
class SettingsReset extends SettingsState {
  const SettingsReset();
}

/// State when settings are exported
class SettingsExported extends SettingsState {
  final String exportPath;

  const SettingsExported(this.exportPath);

  @override
  List<Object?> get props => [exportPath];
}

/// State when settings are imported
class SettingsImported extends SettingsState {
  final Map<String, dynamic> settings;

  const SettingsImported(this.settings);

  @override
  List<Object?> get props => [settings];
}

/// Error state when settings operations fail
class SettingsError extends SettingsState {
  final String message;

  const SettingsError(this.message);

  @override
  List<Object?> get props => [message];
}
