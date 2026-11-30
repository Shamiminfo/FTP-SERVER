import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

/// Base class for all settings-related events
abstract class SettingsEvent extends Equatable {
  const SettingsEvent();

  @override
  List<Object?> get props => [];
}

/// Event to load app settings
class LoadSettings extends SettingsEvent {
  const LoadSettings();
}

/// Event to change theme mode
class ChangeThemeMode extends SettingsEvent {
  final ThemeMode themeMode;

  const ChangeThemeMode(this.themeMode);

  @override
  List<Object?> get props => [themeMode];
}

/// Event to toggle theme
class ToggleTheme extends SettingsEvent {
  const ToggleTheme();
}

/// Event to change language
class ChangeLanguage extends SettingsEvent {
  final Locale locale;

  const ChangeLanguage(this.locale);

  @override
  List<Object?> get props => [locale];
}

/// Event to update FTP settings
class UpdateFtpSettings extends SettingsEvent {
  final Map<String, dynamic> settings;

  const UpdateFtpSettings(this.settings);

  @override
  List<Object?> get props => [settings];
}

/// Event to reset settings to default
class ResetSettings extends SettingsEvent {
  const ResetSettings();
}

/// Event to export settings
class ExportSettings extends SettingsEvent {
  const ExportSettings();
}

/// Event to import settings
class ImportSettings extends SettingsEvent {
  final Map<String, dynamic> settings;

  const ImportSettings(this.settings);

  @override
  List<Object?> get props => [settings];
}
