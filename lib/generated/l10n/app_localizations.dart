import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_bn.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('bn'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'FTP Server'**
  String get appTitle;

  /// No description provided for @appDescription.
  ///
  /// In en, this message translates to:
  /// **'Share files over Wi-Fi with modern UI'**
  String get appDescription;

  /// No description provided for @startServer.
  ///
  /// In en, this message translates to:
  /// **'Start Server'**
  String get startServer;

  /// No description provided for @stopServer.
  ///
  /// In en, this message translates to:
  /// **'Stop Server'**
  String get stopServer;

  /// No description provided for @serverRunning.
  ///
  /// In en, this message translates to:
  /// **'Server Running'**
  String get serverRunning;

  /// No description provided for @serverStopped.
  ///
  /// In en, this message translates to:
  /// **'Server stopped successfully'**
  String get serverStopped;

  /// No description provided for @startingServer.
  ///
  /// In en, this message translates to:
  /// **'Starting Server...'**
  String get startingServer;

  /// No description provided for @stoppingServer.
  ///
  /// In en, this message translates to:
  /// **'Stopping Server...'**
  String get stoppingServer;

  /// No description provided for @currentAddress.
  ///
  /// In en, this message translates to:
  /// **'Current Address'**
  String get currentAddress;

  /// No description provided for @serverAddress.
  ///
  /// In en, this message translates to:
  /// **'Server Address'**
  String get serverAddress;

  /// No description provided for @port.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get port;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @shareFolder.
  ///
  /// In en, this message translates to:
  /// **'Share Folder'**
  String get shareFolder;

  /// No description provided for @qrCode.
  ///
  /// In en, this message translates to:
  /// **'QR Code'**
  String get qrCode;

  /// No description provided for @scanToConnect.
  ///
  /// In en, this message translates to:
  /// **'Scan to Connect'**
  String get scanToConnect;

  /// No description provided for @copyAddress.
  ///
  /// In en, this message translates to:
  /// **'Copy Address'**
  String get copyAddress;

  /// No description provided for @shareAddress.
  ///
  /// In en, this message translates to:
  /// **'Share Address'**
  String get shareAddress;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @systemTheme.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get systemTheme;

  /// No description provided for @lightTheme.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get lightTheme;

  /// No description provided for @darkTheme.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get darkTheme;

  /// No description provided for @ftpSettings.
  ///
  /// In en, this message translates to:
  /// **'FTP Settings'**
  String get ftpSettings;

  /// No description provided for @serverPort.
  ///
  /// In en, this message translates to:
  /// **'Server Port'**
  String get serverPort;

  /// No description provided for @enableAuth.
  ///
  /// In en, this message translates to:
  /// **'Enable Authentication'**
  String get enableAuth;

  /// No description provided for @readOnlyMode.
  ///
  /// In en, this message translates to:
  /// **'Read Only Mode'**
  String get readOnlyMode;

  /// No description provided for @autoStart.
  ///
  /// In en, this message translates to:
  /// **'Auto Start on App Launch'**
  String get autoStart;

  /// No description provided for @networkSettings.
  ///
  /// In en, this message translates to:
  /// **'Network Settings'**
  String get networkSettings;

  /// No description provided for @wifiRequired.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi Required'**
  String get wifiRequired;

  /// No description provided for @hotspotMode.
  ///
  /// In en, this message translates to:
  /// **'Hotspot Mode'**
  String get hotspotMode;

  /// No description provided for @autoHotspot.
  ///
  /// In en, this message translates to:
  /// **'Auto Start Hotspot'**
  String get autoHotspot;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacy;

  /// No description provided for @terms.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get terms;

  /// No description provided for @logs.
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get logs;

  /// No description provided for @transferLogs.
  ///
  /// In en, this message translates to:
  /// **'Transfer Logs'**
  String get transferLogs;

  /// No description provided for @clearLogs.
  ///
  /// In en, this message translates to:
  /// **'Clear Logs'**
  String get clearLogs;

  /// No description provided for @noLogs.
  ///
  /// In en, this message translates to:
  /// **'No transfer logs yet'**
  String get noLogs;

  /// No description provided for @permissions.
  ///
  /// In en, this message translates to:
  /// **'PERMISSIONS'**
  String get permissions;

  /// No description provided for @storagePermission.
  ///
  /// In en, this message translates to:
  /// **'Storage Permission'**
  String get storagePermission;

  /// No description provided for @wifiPermission.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi Permission'**
  String get wifiPermission;

  /// No description provided for @grantPermission.
  ///
  /// In en, this message translates to:
  /// **'Grant Permission'**
  String get grantPermission;

  /// No description provided for @wifiNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi not connected'**
  String get wifiNotConnected;

  /// No description provided for @permissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Permission denied'**
  String get permissionDenied;

  /// No description provided for @serverStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to start server'**
  String get serverStartFailed;

  /// No description provided for @serverStopFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to stop server'**
  String get serverStopFailed;

  /// No description provided for @invalidPort.
  ///
  /// In en, this message translates to:
  /// **'Invalid port number'**
  String get invalidPort;

  /// No description provided for @portInUse.
  ///
  /// In en, this message translates to:
  /// **'Port already in use'**
  String get portInUse;

  /// No description provided for @serverStarted.
  ///
  /// In en, this message translates to:
  /// **'Server started successfully'**
  String get serverStarted;

  /// No description provided for @addressCopied.
  ///
  /// In en, this message translates to:
  /// **'Address copied to clipboard'**
  String get addressCopied;

  /// No description provided for @settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Settings saved successfully'**
  String get settingsSaved;

  /// No description provided for @stopServerConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to stop the server?'**
  String get stopServerConfirm;

  /// No description provided for @clearLogsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to clear all logs?'**
  String get clearLogsConfirm;

  /// No description provided for @resetSettingsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to reset all settings?'**
  String get resetSettingsConfirm;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @userManagement.
  ///
  /// In en, this message translates to:
  /// **'User Management'**
  String get userManagement;

  /// No description provided for @addUser.
  ///
  /// In en, this message translates to:
  /// **'Add User'**
  String get addUser;

  /// No description provided for @editUser.
  ///
  /// In en, this message translates to:
  /// **'Edit User'**
  String get editUser;

  /// No description provided for @deleteUser.
  ///
  /// In en, this message translates to:
  /// **'Delete User'**
  String get deleteUser;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get role;

  /// No description provided for @admin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get admin;

  /// No description provided for @user.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get user;

  /// No description provided for @rootPath.
  ///
  /// In en, this message translates to:
  /// **'Root Path'**
  String get rootPath;

  /// No description provided for @maxConnections.
  ///
  /// In en, this message translates to:
  /// **'Max Connections'**
  String get maxConnections;

  /// No description provided for @maxFileSize.
  ///
  /// In en, this message translates to:
  /// **'Max File Size'**
  String get maxFileSize;

  /// No description provided for @required.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get required;

  /// No description provided for @min3Characters.
  ///
  /// In en, this message translates to:
  /// **'Min 3 characters'**
  String get min3Characters;

  /// No description provided for @min6Characters.
  ///
  /// In en, this message translates to:
  /// **'Min 6 characters'**
  String get min6Characters;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get changePassword;

  /// No description provided for @update.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get update;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @deleteUserConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete user \"{username}\"?'**
  String deleteUserConfirm(Object username);

  /// No description provided for @noUsersFound.
  ///
  /// In en, this message translates to:
  /// **'No users found'**
  String get noUsersFound;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @loadingSettings.
  ///
  /// In en, this message translates to:
  /// **'Loading settings...'**
  String get loadingSettings;

  /// No description provided for @ftpServerSettings.
  ///
  /// In en, this message translates to:
  /// **'FTP Server Settings'**
  String get ftpServerSettings;

  /// No description provided for @configureServerPreferences.
  ///
  /// In en, this message translates to:
  /// **'Configure your server preferences'**
  String get configureServerPreferences;

  /// No description provided for @quickSettings.
  ///
  /// In en, this message translates to:
  /// **'Quick Settings'**
  String get quickSettings;

  /// No description provided for @serverConfiguration.
  ///
  /// In en, this message translates to:
  /// **'Server Configuration'**
  String get serverConfiguration;

  /// No description provided for @security.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get security;

  /// No description provided for @logging.
  ///
  /// In en, this message translates to:
  /// **'Logging'**
  String get logging;

  /// No description provided for @advanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get advanced;

  /// No description provided for @ftpServerPort.
  ///
  /// In en, this message translates to:
  /// **'FTP server port'**
  String get ftpServerPort;

  /// No description provided for @defaultFtpUsername.
  ///
  /// In en, this message translates to:
  /// **'Default FTP username'**
  String get defaultFtpUsername;

  /// No description provided for @defaultFtpPassword.
  ///
  /// In en, this message translates to:
  /// **'Default FTP password'**
  String get defaultFtpPassword;

  /// No description provided for @ftpRootDirectoryPath.
  ///
  /// In en, this message translates to:
  /// **'FTP root directory path'**
  String get ftpRootDirectoryPath;

  /// No description provided for @maximumConcurrentConnections.
  ///
  /// In en, this message translates to:
  /// **'Maximum concurrent connections'**
  String get maximumConcurrentConnections;

  /// No description provided for @enableAuthentication.
  ///
  /// In en, this message translates to:
  /// **'Enable Authentication'**
  String get enableAuthentication;

  /// No description provided for @allowAnonymousAccess.
  ///
  /// In en, this message translates to:
  /// **'Allow Anonymous Access'**
  String get allowAnonymousAccess;

  /// No description provided for @requireSecureConnection.
  ///
  /// In en, this message translates to:
  /// **'Require Secure Connection'**
  String get requireSecureConnection;

  /// No description provided for @enableLogging.
  ///
  /// In en, this message translates to:
  /// **'Enable Logging'**
  String get enableLogging;

  /// No description provided for @logLevel.
  ///
  /// In en, this message translates to:
  /// **'Log Level'**
  String get logLevel;

  /// No description provided for @logFile.
  ///
  /// In en, this message translates to:
  /// **'Log File'**
  String get logFile;

  /// No description provided for @maxLogFileSize.
  ///
  /// In en, this message translates to:
  /// **'Max Log File Size'**
  String get maxLogFileSize;

  /// No description provided for @autoStartServer.
  ///
  /// In en, this message translates to:
  /// **'Auto Start Server'**
  String get autoStartServer;

  /// No description provided for @showHiddenFiles.
  ///
  /// In en, this message translates to:
  /// **'Show Hidden Files'**
  String get showHiddenFiles;

  /// No description provided for @enableFileFiltering.
  ///
  /// In en, this message translates to:
  /// **'Enable File Filtering'**
  String get enableFileFiltering;

  /// No description provided for @allowedFileTypes.
  ///
  /// In en, this message translates to:
  /// **'Allowed File Types'**
  String get allowedFileTypes;

  /// No description provided for @blockedFileTypes.
  ///
  /// In en, this message translates to:
  /// **'Blocked File Types'**
  String get blockedFileTypes;

  /// No description provided for @saveSettings.
  ///
  /// In en, this message translates to:
  /// **'Save Settings'**
  String get saveSettings;

  /// No description provided for @resetToDefaults.
  ///
  /// In en, this message translates to:
  /// **'Reset to Defaults'**
  String get resetToDefaults;

  /// No description provided for @resetToDefaultsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to reset all settings to their default values? This action cannot be undone.'**
  String get resetToDefaultsConfirm;

  /// No description provided for @validationError.
  ///
  /// In en, this message translates to:
  /// **'Validation Error'**
  String get validationError;

  /// No description provided for @failedToSaveSettings.
  ///
  /// In en, this message translates to:
  /// **'Could not save your preferences. Please try again. (Error: {error})'**
  String failedToSaveSettings(Object error);

  /// No description provided for @settingsSavedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Settings saved successfully'**
  String get settingsSavedSuccessfully;

  /// No description provided for @failedToCreateUser.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t create the user. Please check the details and try again. (Error: {error})'**
  String failedToCreateUser(Object error);

  /// No description provided for @failedToUpdateUser.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t update the user information. Please try again. (Error: {error})'**
  String failedToUpdateUser(Object error);

  /// No description provided for @usernameAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'This username is already taken. Please choose a different one.'**
  String get usernameAlreadyExists;

  /// No description provided for @failedToLoadUsers.
  ///
  /// In en, this message translates to:
  /// **'Having trouble loading the user list. Please refresh the page. (Error: {error})'**
  String failedToLoadUsers(Object error);

  /// No description provided for @quickConnect.
  ///
  /// In en, this message translates to:
  /// **'Quick Connect'**
  String get quickConnect;

  /// No description provided for @scanQrCodeToConnect.
  ///
  /// In en, this message translates to:
  /// **'Scan QR code to connect'**
  String get scanQrCodeToConnect;

  /// No description provided for @addressCopiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Address copied to clipboard'**
  String get addressCopiedToClipboard;

  /// No description provided for @fileFiltering.
  ///
  /// In en, this message translates to:
  /// **'File Filtering'**
  String get fileFiltering;

  /// No description provided for @securityModeSomeFilesHidden.
  ///
  /// In en, this message translates to:
  /// **'Security mode - Some files hidden'**
  String get securityModeSomeFilesHidden;

  /// No description provided for @fullAccessAllFilesVisible.
  ///
  /// In en, this message translates to:
  /// **'Full access - All files visible'**
  String get fullAccessAllFilesVisible;

  /// No description provided for @notAvailable.
  ///
  /// In en, this message translates to:
  /// **'Not Available'**
  String get notAvailable;

  /// No description provided for @port2121.
  ///
  /// In en, this message translates to:
  /// **'Port: 2121'**
  String get port2121;

  /// No description provided for @processing.
  ///
  /// In en, this message translates to:
  /// **'Processing...'**
  String get processing;

  /// No description provided for @storagePermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Storage Permission Required'**
  String get storagePermissionRequired;

  /// No description provided for @storagePermissionMessage.
  ///
  /// In en, this message translates to:
  /// **'This app needs storage permission to work as an FTP server. Please grant file access permission in the app settings.'**
  String get storagePermissionMessage;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get openSettings;

  /// No description provided for @logsScreenComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Logs Screen - Coming Soon'**
  String get logsScreenComingSoon;

  /// No description provided for @selectTheme.
  ///
  /// In en, this message translates to:
  /// **'Select Theme'**
  String get selectTheme;

  /// No description provided for @lightMode.
  ///
  /// In en, this message translates to:
  /// **'Light Mode'**
  String get lightMode;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark Mode'**
  String get darkMode;

  /// No description provided for @systemDefault.
  ///
  /// In en, this message translates to:
  /// **'System Default'**
  String get systemDefault;

  /// No description provided for @cleanAndBrightInterface.
  ///
  /// In en, this message translates to:
  /// **'Clean and bright interface'**
  String get cleanAndBrightInterface;

  /// No description provided for @easyOnTheEyes.
  ///
  /// In en, this message translates to:
  /// **'Easy on the eyes'**
  String get easyOnTheEyes;

  /// No description provided for @followsDeviceSetting.
  ///
  /// In en, this message translates to:
  /// **'Follows device setting'**
  String get followsDeviceSetting;

  /// No description provided for @selectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Select Language'**
  String get selectLanguage;

  /// No description provided for @globalLanguage.
  ///
  /// In en, this message translates to:
  /// **'Global language'**
  String get globalLanguage;

  /// No description provided for @nativeLanguage.
  ///
  /// In en, this message translates to:
  /// **'Native language'**
  String get nativeLanguage;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// No description provided for @searchUsers.
  ///
  /// In en, this message translates to:
  /// **'Search users...'**
  String get searchUsers;

  /// No description provided for @userAddedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'User added successfully'**
  String get userAddedSuccessfully;

  /// No description provided for @userUpdatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'User updated successfully'**
  String get userUpdatedSuccessfully;

  /// No description provided for @userDeletedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'User deleted successfully'**
  String get userDeletedSuccessfully;

  /// No description provided for @userStatusChangedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'User status changed successfully'**
  String get userStatusChangedSuccessfully;

  /// No description provided for @failedToDeleteUser.
  ///
  /// In en, this message translates to:
  /// **'Could not delete this user. Please try again. (Error: {error})'**
  String failedToDeleteUser(Object error);

  /// No description provided for @failedToChangeUserStatus.
  ///
  /// In en, this message translates to:
  /// **'Could not change the user\'s status. Please try again. (Error: {error})'**
  String failedToChangeUserStatus(Object error);

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @ftpServer.
  ///
  /// In en, this message translates to:
  /// **'FTP Server'**
  String get ftpServer;

  /// No description provided for @running.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get running;

  /// No description provided for @stopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get stopped;

  /// No description provided for @on.
  ///
  /// In en, this message translates to:
  /// **'ON'**
  String get on;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'OFF'**
  String get off;

  /// No description provided for @started.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get started;

  /// No description provided for @connections.
  ///
  /// In en, this message translates to:
  /// **'Connections'**
  String get connections;

  /// No description provided for @basicInformation.
  ///
  /// In en, this message translates to:
  /// **'Basic Information'**
  String get basicInformation;

  /// No description provided for @enterUsername.
  ///
  /// In en, this message translates to:
  /// **'Enter username'**
  String get enterUsername;

  /// No description provided for @usernameRequired.
  ///
  /// In en, this message translates to:
  /// **'Username is required'**
  String get usernameRequired;

  /// No description provided for @usernameMin3Characters.
  ///
  /// In en, this message translates to:
  /// **'Username must be at least 3 characters'**
  String get usernameMin3Characters;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get newPassword;

  /// No description provided for @enterNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter new password'**
  String get enterNewPassword;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Password is required'**
  String get passwordRequired;

  /// No description provided for @passwordMin6Characters.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get passwordMin6Characters;

  /// No description provided for @folderAccess.
  ///
  /// In en, this message translates to:
  /// **'Folder Access'**
  String get folderAccess;

  /// No description provided for @useDefault.
  ///
  /// In en, this message translates to:
  /// **'Use Default'**
  String get useDefault;

  /// No description provided for @mainStorage.
  ///
  /// In en, this message translates to:
  /// **'Main Storage'**
  String get mainStorage;

  /// No description provided for @useCustom.
  ///
  /// In en, this message translates to:
  /// **'Use Custom'**
  String get useCustom;

  /// No description provided for @selectFolder.
  ///
  /// In en, this message translates to:
  /// **'Select Folder'**
  String get selectFolder;

  /// No description provided for @selectCustomFolder.
  ///
  /// In en, this message translates to:
  /// **'Select Custom Folder'**
  String get selectCustomFolder;

  /// No description provided for @userWillHaveAccessToSelectedFolder.
  ///
  /// In en, this message translates to:
  /// **'User will have access to the selected folder'**
  String get userWillHaveAccessToSelectedFolder;

  /// No description provided for @userWillHaveAccessToMainStorageFolder.
  ///
  /// In en, this message translates to:
  /// **'User will have access to the main storage folder'**
  String get userWillHaveAccessToMainStorageFolder;

  /// No description provided for @userRole.
  ///
  /// In en, this message translates to:
  /// **'User Role'**
  String get userRole;

  /// No description provided for @noCustomRolesAvailable.
  ///
  /// In en, this message translates to:
  /// **'No custom roles available'**
  String get noCustomRolesAvailable;

  /// No description provided for @selectCustomRole.
  ///
  /// In en, this message translates to:
  /// **'Select Custom Role'**
  String get selectCustomRole;

  /// No description provided for @updateUser.
  ///
  /// In en, this message translates to:
  /// **'Update User'**
  String get updateUser;

  /// No description provided for @pleaseSelectCustomRole.
  ///
  /// In en, this message translates to:
  /// **'Please select a custom role'**
  String get pleaseSelectCustomRole;

  /// No description provided for @errorLoadingFolders.
  ///
  /// In en, this message translates to:
  /// **'Could not load the folders. Please ensure you have granted storage permissions. (Error: {error})'**
  String errorLoadingFolders(Object error);

  /// No description provided for @errorLoadingCustomRoles.
  ///
  /// In en, this message translates to:
  /// **'Could not load custom roles. (Error: {error})'**
  String errorLoadingCustomRoles(Object error);

  /// No description provided for @errorUpdatingUser.
  ///
  /// In en, this message translates to:
  /// **'Could not update user details. Please try again. (Error: {error})'**
  String errorUpdatingUser(Object error);

  /// No description provided for @clearAllLogs.
  ///
  /// In en, this message translates to:
  /// **'Clear All Logs'**
  String get clearAllLogs;

  /// No description provided for @clearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear All'**
  String get clearAll;

  /// No description provided for @activityLogsCleared.
  ///
  /// In en, this message translates to:
  /// **'Activity logs cleared'**
  String get activityLogsCleared;

  /// No description provided for @prunedLogs.
  ///
  /// In en, this message translates to:
  /// **'Pruned {pruned} log entries older than 30 days'**
  String prunedLogs(Object pruned);

  /// No description provided for @copyAll.
  ///
  /// In en, this message translates to:
  /// **'Copy All'**
  String get copyAll;

  /// No description provided for @activityLogs.
  ///
  /// In en, this message translates to:
  /// **'Activity Logs'**
  String get activityLogs;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @exportAsCSV.
  ///
  /// In en, this message translates to:
  /// **'Export as CSV'**
  String get exportAsCSV;

  /// No description provided for @exportAsJSON.
  ///
  /// In en, this message translates to:
  /// **'Export as JSON'**
  String get exportAsJSON;

  /// No description provided for @autoPrune.
  ///
  /// In en, this message translates to:
  /// **'Auto-Prune (>30 days)'**
  String get autoPrune;

  /// No description provided for @clearDateFilter.
  ///
  /// In en, this message translates to:
  /// **'Clear date filter'**
  String get clearDateFilter;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @shareLink.
  ///
  /// In en, this message translates to:
  /// **'Share Link'**
  String get shareLink;

  /// No description provided for @copyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy Link'**
  String get copyLink;

  /// No description provided for @addFirstUser.
  ///
  /// In en, this message translates to:
  /// **'Add First User'**
  String get addFirstUser;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear Search'**
  String get clearSearch;

  /// No description provided for @viewDetails.
  ///
  /// In en, this message translates to:
  /// **'View Details'**
  String get viewDetails;

  /// No description provided for @createRole.
  ///
  /// In en, this message translates to:
  /// **'Create Role'**
  String get createRole;

  /// No description provided for @editRole.
  ///
  /// In en, this message translates to:
  /// **'Edit Role'**
  String get editRole;

  /// No description provided for @newRole.
  ///
  /// In en, this message translates to:
  /// **'New Role'**
  String get newRole;

  /// No description provided for @createFirstRole.
  ///
  /// In en, this message translates to:
  /// **'Create First Role'**
  String get createFirstRole;

  /// No description provided for @restoreDefaultRoles.
  ///
  /// In en, this message translates to:
  /// **'Restore Default Roles'**
  String get restoreDefaultRoles;

  /// No description provided for @restoreDefaultRolesDesc.
  ///
  /// In en, this message translates to:
  /// **'Creates File Manager, Read Only, and Guest roles. Existing roles will remain unchanged.'**
  String get restoreDefaultRolesDesc;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @roleName.
  ///
  /// In en, this message translates to:
  /// **'Role Name'**
  String get roleName;

  /// No description provided for @enterRoleName.
  ///
  /// In en, this message translates to:
  /// **'Enter role name (e.g., Admin, Manager)'**
  String get enterRoleName;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @enterRoleDesc.
  ///
  /// In en, this message translates to:
  /// **'Enter role description (optional)'**
  String get enterRoleDesc;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get selectAll;

  /// No description provided for @pleaseSelectPermission.
  ///
  /// In en, this message translates to:
  /// **'Please select at least one permission'**
  String get pleaseSelectPermission;

  /// No description provided for @roleUpdatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Role updated successfully'**
  String get roleUpdatedSuccessfully;

  /// No description provided for @roleCreatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Role created successfully'**
  String get roleCreatedSuccessfully;

  /// No description provided for @createRoleFirst.
  ///
  /// In en, this message translates to:
  /// **'Create a Role first'**
  String get createRoleFirst;

  /// No description provided for @plusNewRole.
  ///
  /// In en, this message translates to:
  /// **'+ New Role'**
  String get plusNewRole;

  /// No description provided for @continueText.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueText;

  /// No description provided for @switchAndRestart.
  ///
  /// In en, this message translates to:
  /// **'Switch & Restart'**
  String get switchAndRestart;

  /// No description provided for @errorSwitchingMode.
  ///
  /// In en, this message translates to:
  /// **'Error switching mode: {error}'**
  String errorSwitchingMode(Object error);

  /// No description provided for @couldNotOpenBrowser.
  ///
  /// In en, this message translates to:
  /// **'Could not open browser: {error}'**
  String couldNotOpenBrowser(Object error);

  /// No description provided for @openInBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in Browser'**
  String get openInBrowser;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @passwordCopied.
  ///
  /// In en, this message translates to:
  /// **'Password copied'**
  String get passwordCopied;

  /// No description provided for @serverDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Server Disconnected'**
  String get serverDisconnected;

  /// No description provided for @newClientConnected.
  ///
  /// In en, this message translates to:
  /// **'New Client Connected'**
  String get newClientConnected;

  /// No description provided for @clientDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Client Disconnected'**
  String get clientDisconnected;

  /// No description provided for @securityAlert.
  ///
  /// In en, this message translates to:
  /// **'Security Alert'**
  String get securityAlert;

  /// No description provided for @notificationFtpServerRunning.
  ///
  /// In en, this message translates to:
  /// **'FTP Server Running'**
  String get notificationFtpServerRunning;

  /// No description provided for @notificationFtpServerStopped.
  ///
  /// In en, this message translates to:
  /// **'FTP Server Stopped'**
  String get notificationFtpServerStopped;

  /// No description provided for @stopServerAction.
  ///
  /// In en, this message translates to:
  /// **'Stop Server'**
  String get stopServerAction;

  /// No description provided for @userCreatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'User \"{username}\" created successfully'**
  String userCreatedSuccessfully(Object username);

  /// No description provided for @errorCreatingUser.
  ///
  /// In en, this message translates to:
  /// **'Error creating user: {error}'**
  String errorCreatingUser(Object error);

  /// No description provided for @noNetworkConnection.
  ///
  /// In en, this message translates to:
  /// **'No network connection. Please connect to WiFi or mobile data.'**
  String get noNetworkConnection;

  /// No description provided for @storagePermissionRequiredFtp.
  ///
  /// In en, this message translates to:
  /// **'Storage permission required to start FTP server'**
  String get storagePermissionRequiredFtp;

  /// No description provided for @ipAddressNotFound.
  ///
  /// In en, this message translates to:
  /// **'Device IP address not found. Please check your network connection.'**
  String get ipAddressNotFound;

  /// No description provided for @serverStartFailedPortInUse.
  ///
  /// In en, this message translates to:
  /// **'Failed to start FTP/FTPS server. The server might already be running or the port is in use.'**
  String get serverStartFailedPortInUse;

  /// No description provided for @serverPairStarted.
  ///
  /// In en, this message translates to:
  /// **'{mode} Server pair started successfully'**
  String serverPairStarted(Object mode);

  /// No description provided for @serverPairStopped.
  ///
  /// In en, this message translates to:
  /// **'Server pair stopped'**
  String get serverPairStopped;

  /// No description provided for @gettingNetworkInfo.
  ///
  /// In en, this message translates to:
  /// **'Getting network information...'**
  String get gettingNetworkInfo;

  /// No description provided for @startingFtpServer.
  ///
  /// In en, this message translates to:
  /// **'Starting FTP server...'**
  String get startingFtpServer;

  /// No description provided for @switchToSecureMode.
  ///
  /// In en, this message translates to:
  /// **'Switch to Secure Mode?'**
  String get switchToSecureMode;

  /// No description provided for @switchToStandardMode.
  ///
  /// In en, this message translates to:
  /// **'Switch to Standard Mode?'**
  String get switchToStandardMode;

  /// No description provided for @secureModeWarning.
  ///
  /// In en, this message translates to:
  /// **'Current standard services (FTP & HTTP) will be stopped before starting secure services (FTPS & HTTPS).'**
  String get secureModeWarning;

  /// No description provided for @standardModeWarning.
  ///
  /// In en, this message translates to:
  /// **'Current secure services (FTPS & HTTPS) will be stopped before starting standard services (FTP & HTTP).'**
  String get standardModeWarning;

  /// No description provided for @activeConnectionsWarning.
  ///
  /// In en, this message translates to:
  /// **'{count} active connection(s) will be disconnected immediately.'**
  String activeConnectionsWarning(Object count);

  /// No description provided for @urlCopied.
  ///
  /// In en, this message translates to:
  /// **'{label} URL copied'**
  String urlCopied(Object label);

  /// No description provided for @clearAllFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear all filters'**
  String get clearAllFilters;

  /// No description provided for @noRolesYet.
  ///
  /// In en, this message translates to:
  /// **'No Roles Yet'**
  String get noRolesYet;

  /// No description provided for @restoreDefaults.
  ///
  /// In en, this message translates to:
  /// **'Restore Defaults'**
  String get restoreDefaults;

  /// No description provided for @deleteRole.
  ///
  /// In en, this message translates to:
  /// **'Delete Role'**
  String get deleteRole;

  /// No description provided for @selectRole.
  ///
  /// In en, this message translates to:
  /// **'Select Role'**
  String get selectRole;

  /// No description provided for @createUser.
  ///
  /// In en, this message translates to:
  /// **'Create User'**
  String get createUser;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get saveChanges;

  /// No description provided for @defaultRolesRestored.
  ///
  /// In en, this message translates to:
  /// **'Default roles restored'**
  String get defaultRolesRestored;

  /// No description provided for @copiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'{item} copied to clipboard'**
  String copiedToClipboard(Object item);

  /// No description provided for @errorLoadingUsers.
  ///
  /// In en, this message translates to:
  /// **'Error loading users: {error}'**
  String errorLoadingUsers(Object error);

  /// No description provided for @userDeleted.
  ///
  /// In en, this message translates to:
  /// **'User \"{username}\" deleted'**
  String userDeleted(Object username);

  /// No description provided for @errorDeletingUser.
  ///
  /// In en, this message translates to:
  /// **'Error deleting user: {error}'**
  String errorDeletingUser(Object error);

  /// No description provided for @errorCreatingRole.
  ///
  /// In en, this message translates to:
  /// **'Error creating role: {error}'**
  String errorCreatingRole(Object error);

  /// No description provided for @errorUpdatingRole.
  ///
  /// In en, this message translates to:
  /// **'Error updating role: {error}'**
  String errorUpdatingRole(Object error);

  /// No description provided for @cannotDeleteRoleUsed.
  ///
  /// In en, this message translates to:
  /// **'Cannot delete: role is used by {count} user(s)'**
  String cannotDeleteRoleUsed(Object count);

  /// No description provided for @roleDeleted.
  ///
  /// In en, this message translates to:
  /// **'Role \"{roleName}\" deleted'**
  String roleDeleted(Object roleName);

  /// No description provided for @errorDeletingRole.
  ///
  /// In en, this message translates to:
  /// **'Error deleting role: {error}'**
  String errorDeletingRole(Object error);

  /// No description provided for @errorString.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String errorString(Object error);

  /// No description provided for @permissionsCountAndDesc.
  ///
  /// In en, this message translates to:
  /// **'{count} permissions — {description}'**
  String permissionsCountAndDesc(Object count, Object description);

  /// No description provided for @navServer.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get navServer;

  /// No description provided for @navUsers.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get navUsers;

  /// No description provided for @navLogs.
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get navLogs;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @roles.
  ///
  /// In en, this message translates to:
  /// **'Roles'**
  String get roles;

  /// No description provided for @users.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get users;

  /// No description provided for @noUsersYet.
  ///
  /// In en, this message translates to:
  /// **'No Users Yet'**
  String get noUsersYet;

  /// No description provided for @addFirstUserSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add your first FTP user to get started'**
  String get addFirstUserSubtitle;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No Results'**
  String get noResults;

  /// No description provided for @noUsersMatch.
  ///
  /// In en, this message translates to:
  /// **'No users match \"{query}\"'**
  String noUsersMatch(Object query);

  /// No description provided for @userCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 user} other{{count} users}}'**
  String userCount(num count);

  /// No description provided for @usersOfTotal.
  ///
  /// In en, this message translates to:
  /// **'{filtered} of {total} users'**
  String usersOfTotal(Object filtered, Object total);

  /// No description provided for @activeStatus.
  ///
  /// In en, this message translates to:
  /// **'Active {count}'**
  String activeStatus(Object count);

  /// No description provided for @noRole.
  ///
  /// In en, this message translates to:
  /// **'No Role'**
  String get noRole;

  /// No description provided for @unknownRole.
  ///
  /// In en, this message translates to:
  /// **'Unknown Role'**
  String get unknownRole;

  /// No description provided for @created.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get created;

  /// No description provided for @accessPath.
  ///
  /// In en, this message translates to:
  /// **'Access Path'**
  String get accessPath;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// No description provided for @roleDetails.
  ///
  /// In en, this message translates to:
  /// **'Role Details'**
  String get roleDetails;

  /// No description provided for @enterRoleNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Content Manager'**
  String get enterRoleNameHint;

  /// No description provided for @roleNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Role name is required'**
  String get roleNameRequired;

  /// No description provided for @atLeast3Characters.
  ///
  /// In en, this message translates to:
  /// **'At least 3 characters required'**
  String get atLeast3Characters;

  /// No description provided for @maximum50Characters.
  ///
  /// In en, this message translates to:
  /// **'Maximum 50 characters allowed'**
  String get maximum50Characters;

  /// No description provided for @descriptionOptional.
  ///
  /// In en, this message translates to:
  /// **'Description (Optional)'**
  String get descriptionOptional;

  /// No description provided for @whatThisRoleIsFor.
  ///
  /// In en, this message translates to:
  /// **'What this role is for'**
  String get whatThisRoleIsFor;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @priorityLabel.
  ///
  /// In en, this message translates to:
  /// **'Priority: {priority}'**
  String priorityLabel(Object priority);

  /// No description provided for @rolesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 role} other{{count} roles}}'**
  String rolesCount(num count);

  /// No description provided for @createRolesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create roles to define permissions for users'**
  String get createRolesSubtitle;

  /// No description provided for @deleteRoleConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{roleName}\"? Users with this role will lose their permissions.'**
  String deleteRoleConfirm(Object roleName);

  /// No description provided for @initialSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Administrator Account'**
  String get initialSetupTitle;

  /// No description provided for @initialSetupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set up a secure administrator username and password before starting the server.'**
  String get initialSetupSubtitle;

  /// No description provided for @adminUsername.
  ///
  /// In en, this message translates to:
  /// **'Administrator Username'**
  String get adminUsername;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPassword;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDoNotMatch;

  /// No description provided for @passwordMinLength.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get passwordMinLength;

  /// No description provided for @usernameMinLength.
  ///
  /// In en, this message translates to:
  /// **'Username must be at least 3 characters'**
  String get usernameMinLength;

  /// No description provided for @createAdminAndContinue.
  ///
  /// In en, this message translates to:
  /// **'Create Account & Continue'**
  String get createAdminAndContinue;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['bn', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'bn':
      return AppLocalizationsBn();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
