// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'FTP Server';

  @override
  String get appDescription => 'Share files over Wi-Fi with modern UI';

  @override
  String get startServer => 'Start Server';

  @override
  String get stopServer => 'Stop Server';

  @override
  String get serverRunning => 'Server Running';

  @override
  String get serverStopped => 'Server stopped successfully';

  @override
  String get startingServer => 'Starting Server...';

  @override
  String get stoppingServer => 'Stopping Server...';

  @override
  String get currentAddress => 'Current Address';

  @override
  String get serverAddress => 'Server Address';

  @override
  String get port => 'Port';

  @override
  String get username => 'Username';

  @override
  String get password => 'Password';

  @override
  String get shareFolder => 'Share Folder';

  @override
  String get qrCode => 'QR Code';

  @override
  String get scanToConnect => 'Scan to Connect';

  @override
  String get copyAddress => 'Copy Address';

  @override
  String get shareAddress => 'Share Address';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get theme => 'Theme';

  @override
  String get systemTheme => 'System';

  @override
  String get lightTheme => 'Light';

  @override
  String get darkTheme => 'Dark';

  @override
  String get ftpSettings => 'FTP Settings';

  @override
  String get serverPort => 'Server Port';

  @override
  String get enableAuth => 'Enable Authentication';

  @override
  String get readOnlyMode => 'Read Only Mode';

  @override
  String get autoStart => 'Auto Start on App Launch';

  @override
  String get networkSettings => 'Network Settings';

  @override
  String get wifiRequired => 'Wi-Fi Required';

  @override
  String get hotspotMode => 'Hotspot Mode';

  @override
  String get autoHotspot => 'Auto Start Hotspot';

  @override
  String get about => 'About';

  @override
  String get version => 'Version';

  @override
  String get privacy => 'Privacy Policy';

  @override
  String get terms => 'Terms of Service';

  @override
  String get logs => 'Logs';

  @override
  String get transferLogs => 'Transfer Logs';

  @override
  String get clearLogs => 'Clear Logs';

  @override
  String get noLogs => 'No transfer logs yet';

  @override
  String get permissions => 'PERMISSIONS';

  @override
  String get storagePermission => 'Storage Permission';

  @override
  String get wifiPermission => 'Wi-Fi Permission';

  @override
  String get grantPermission => 'Grant Permission';

  @override
  String get wifiNotConnected => 'Wi-Fi not connected';

  @override
  String get permissionDenied => 'Permission denied';

  @override
  String get serverStartFailed => 'Failed to start server';

  @override
  String get serverStopFailed => 'Failed to stop server';

  @override
  String get invalidPort => 'Invalid port number';

  @override
  String get portInUse => 'Port already in use';

  @override
  String get serverStarted => 'Server started successfully';

  @override
  String get addressCopied => 'Address copied to clipboard';

  @override
  String get settingsSaved => 'Settings saved successfully';

  @override
  String get stopServerConfirm => 'Are you sure you want to stop the server?';

  @override
  String get clearLogsConfirm => 'Are you sure you want to clear all logs?';

  @override
  String get resetSettingsConfirm =>
      'Are you sure you want to reset all settings?';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get reset => 'Reset';

  @override
  String get retry => 'Retry';

  @override
  String get close => 'Close';

  @override
  String get userManagement => 'User Management';

  @override
  String get addUser => 'Add User';

  @override
  String get editUser => 'Edit User';

  @override
  String get deleteUser => 'Delete User';

  @override
  String get email => 'Email';

  @override
  String get role => 'Role';

  @override
  String get admin => 'Admin';

  @override
  String get user => 'User';

  @override
  String get rootPath => 'Root Path';

  @override
  String get maxConnections => 'Max Connections';

  @override
  String get maxFileSize => 'Max File Size';

  @override
  String get required => 'Required';

  @override
  String get min3Characters => 'Min 3 characters';

  @override
  String get min6Characters => 'Min 6 characters';

  @override
  String get changePassword => 'Change Password';

  @override
  String get update => 'Update';

  @override
  String get add => 'Add';

  @override
  String deleteUserConfirm(Object username) {
    return 'Are you sure you want to delete user \"$username\"?';
  }

  @override
  String get noUsersFound => 'No users found';

  @override
  String get all => 'All';

  @override
  String get loadingSettings => 'Loading settings...';

  @override
  String get ftpServerSettings => 'FTP Server Settings';

  @override
  String get configureServerPreferences => 'Configure your server preferences';

  @override
  String get quickSettings => 'Quick Settings';

  @override
  String get serverConfiguration => 'Server Configuration';

  @override
  String get security => 'Security';

  @override
  String get logging => 'Logging';

  @override
  String get advanced => 'Advanced';

  @override
  String get ftpServerPort => 'FTP server port';

  @override
  String get defaultFtpUsername => 'Default FTP username';

  @override
  String get defaultFtpPassword => 'Default FTP password';

  @override
  String get ftpRootDirectoryPath => 'FTP root directory path';

  @override
  String get maximumConcurrentConnections => 'Maximum concurrent connections';

  @override
  String get enableAuthentication => 'Enable Authentication';

  @override
  String get allowAnonymousAccess => 'Allow Anonymous Access';

  @override
  String get requireSecureConnection => 'Require Secure Connection';

  @override
  String get enableLogging => 'Enable Logging';

  @override
  String get logLevel => 'Log Level';

  @override
  String get logFile => 'Log File';

  @override
  String get maxLogFileSize => 'Max Log File Size';

  @override
  String get autoStartServer => 'Auto Start Server';

  @override
  String get showHiddenFiles => 'Show Hidden Files';

  @override
  String get enableFileFiltering => 'Enable File Filtering';

  @override
  String get allowedFileTypes => 'Allowed File Types';

  @override
  String get blockedFileTypes => 'Blocked File Types';

  @override
  String get saveSettings => 'Save Settings';

  @override
  String get resetToDefaults => 'Reset to Defaults';

  @override
  String get resetToDefaultsConfirm =>
      'Are you sure you want to reset all settings to their default values? This action cannot be undone.';

  @override
  String get validationError => 'Validation Error';

  @override
  String failedToSaveSettings(Object error) {
    return 'Could not save your preferences. Please try again. (Error: $error)';
  }

  @override
  String get settingsSavedSuccessfully => 'Settings saved successfully';

  @override
  String failedToCreateUser(Object error) {
    return 'We couldn\'t create the user. Please check the details and try again. (Error: $error)';
  }

  @override
  String failedToUpdateUser(Object error) {
    return 'We couldn\'t update the user information. Please try again. (Error: $error)';
  }

  @override
  String get usernameAlreadyExists =>
      'This username is already taken. Please choose a different one.';

  @override
  String failedToLoadUsers(Object error) {
    return 'Having trouble loading the user list. Please refresh the page. (Error: $error)';
  }

  @override
  String get quickConnect => 'Quick Connect';

  @override
  String get scanQrCodeToConnect => 'Scan QR code to connect';

  @override
  String get addressCopiedToClipboard => 'Address copied to clipboard';

  @override
  String get fileFiltering => 'File Filtering';

  @override
  String get securityModeSomeFilesHidden => 'Security mode - Some files hidden';

  @override
  String get fullAccessAllFilesVisible => 'Full access - All files visible';

  @override
  String get notAvailable => 'Not Available';

  @override
  String get port2121 => 'Port: 2121';

  @override
  String get processing => 'Processing...';

  @override
  String get storagePermissionRequired => 'Storage Permission Required';

  @override
  String get storagePermissionMessage =>
      'This app needs storage permission to work as an FTP server. Please grant file access permission in the app settings.';

  @override
  String get openSettings => 'Open Settings';

  @override
  String get logsScreenComingSoon => 'Logs Screen - Coming Soon';

  @override
  String get selectTheme => 'Select Theme';

  @override
  String get lightMode => 'Light Mode';

  @override
  String get darkMode => 'Dark Mode';

  @override
  String get systemDefault => 'System Default';

  @override
  String get cleanAndBrightInterface => 'Clean and bright interface';

  @override
  String get easyOnTheEyes => 'Easy on the eyes';

  @override
  String get followsDeviceSetting => 'Follows device setting';

  @override
  String get selectLanguage => 'Select Language';

  @override
  String get globalLanguage => 'Global language';

  @override
  String get nativeLanguage => 'Native language';

  @override
  String get optional => 'Optional';

  @override
  String get searchUsers => 'Search users...';

  @override
  String get userAddedSuccessfully => 'User added successfully';

  @override
  String get userUpdatedSuccessfully => 'User updated successfully';

  @override
  String get userDeletedSuccessfully => 'User deleted successfully';

  @override
  String get userStatusChangedSuccessfully =>
      'User status changed successfully';

  @override
  String failedToDeleteUser(Object error) {
    return 'Could not delete this user. Please try again. (Error: $error)';
  }

  @override
  String failedToChangeUserStatus(Object error) {
    return 'Could not change the user\'s status. Please try again. (Error: $error)';
  }

  @override
  String get delete => 'Delete';

  @override
  String get error => 'Error';

  @override
  String get ftpServer => 'FTP Server';

  @override
  String get running => 'Running';

  @override
  String get stopped => 'Stopped';

  @override
  String get on => 'ON';

  @override
  String get off => 'OFF';

  @override
  String get started => 'Started';

  @override
  String get connections => 'Connections';

  @override
  String get basicInformation => 'Basic Information';

  @override
  String get enterUsername => 'Enter username';

  @override
  String get usernameRequired => 'Username is required';

  @override
  String get usernameMin3Characters => 'Username must be at least 3 characters';

  @override
  String get newPassword => 'New Password';

  @override
  String get enterNewPassword => 'Enter new password';

  @override
  String get passwordRequired => 'Password is required';

  @override
  String get passwordMin6Characters => 'Password must be at least 6 characters';

  @override
  String get folderAccess => 'Folder Access';

  @override
  String get useDefault => 'Use Default';

  @override
  String get mainStorage => 'Main Storage';

  @override
  String get useCustom => 'Use Custom';

  @override
  String get selectFolder => 'Select Folder';

  @override
  String get selectCustomFolder => 'Select Custom Folder';

  @override
  String get userWillHaveAccessToSelectedFolder =>
      'User will have access to the selected folder';

  @override
  String get userWillHaveAccessToMainStorageFolder =>
      'User will have access to the main storage folder';

  @override
  String get userRole => 'User Role';

  @override
  String get noCustomRolesAvailable => 'No custom roles available';

  @override
  String get selectCustomRole => 'Select Custom Role';

  @override
  String get updateUser => 'Update User';

  @override
  String get pleaseSelectCustomRole => 'Please select a custom role';

  @override
  String errorLoadingFolders(Object error) {
    return 'Could not load the folders. Please ensure you have granted storage permissions. (Error: $error)';
  }

  @override
  String errorLoadingCustomRoles(Object error) {
    return 'Could not load custom roles. (Error: $error)';
  }

  @override
  String errorUpdatingUser(Object error) {
    return 'Could not update user details. Please try again. (Error: $error)';
  }

  @override
  String get clearAllLogs => 'Clear All Logs';

  @override
  String get clearAll => 'Clear All';

  @override
  String get activityLogsCleared => 'Activity logs cleared';

  @override
  String prunedLogs(Object pruned) {
    return 'Pruned $pruned log entries older than 30 days';
  }

  @override
  String get copyAll => 'Copy All';

  @override
  String get activityLogs => 'Activity Logs';

  @override
  String get filters => 'Filters';

  @override
  String get exportAsCSV => 'Export as CSV';

  @override
  String get exportAsJSON => 'Export as JSON';

  @override
  String get autoPrune => 'Auto-Prune (>30 days)';

  @override
  String get clearDateFilter => 'Clear date filter';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get shareLink => 'Share Link';

  @override
  String get copyLink => 'Copy Link';

  @override
  String get addFirstUser => 'Add First User';

  @override
  String get clearSearch => 'Clear Search';

  @override
  String get viewDetails => 'View Details';

  @override
  String get createRole => 'Create Role';

  @override
  String get editRole => 'Edit Role';

  @override
  String get newRole => 'New Role';

  @override
  String get createFirstRole => 'Create First Role';

  @override
  String get restoreDefaultRoles => 'Restore Default Roles';

  @override
  String get restoreDefaultRolesDesc =>
      'Creates File Manager, Read Only, and Guest roles. Existing roles will remain unchanged.';

  @override
  String get restore => 'Restore';

  @override
  String get roleName => 'Role Name';

  @override
  String get enterRoleName => 'Enter role name (e.g., Admin, Manager)';

  @override
  String get description => 'Description';

  @override
  String get enterRoleDesc => 'Enter role description (optional)';

  @override
  String get selectAll => 'Select All';

  @override
  String get pleaseSelectPermission => 'Please select at least one permission';

  @override
  String get roleUpdatedSuccessfully => 'Role updated successfully';

  @override
  String get roleCreatedSuccessfully => 'Role created successfully';

  @override
  String get createRoleFirst => 'Create a Role first';

  @override
  String get plusNewRole => '+ New Role';

  @override
  String get continueText => 'Continue';

  @override
  String get switchAndRestart => 'Switch & Restart';

  @override
  String errorSwitchingMode(Object error) {
    return 'Error switching mode: $error';
  }

  @override
  String couldNotOpenBrowser(Object error) {
    return 'Could not open browser: $error';
  }

  @override
  String get openInBrowser => 'Open in Browser';

  @override
  String get copy => 'Copy';

  @override
  String get passwordCopied => 'Password copied';

  @override
  String get serverDisconnected => 'Server Disconnected';

  @override
  String get newClientConnected => 'New Client Connected';

  @override
  String get clientDisconnected => 'Client Disconnected';

  @override
  String get securityAlert => 'Security Alert';

  @override
  String get notificationFtpServerRunning => 'FTP Server Running';

  @override
  String get notificationFtpServerStopped => 'FTP Server Stopped';

  @override
  String get stopServerAction => 'Stop Server';

  @override
  String userCreatedSuccessfully(Object username) {
    return 'User \"$username\" created successfully';
  }

  @override
  String errorCreatingUser(Object error) {
    return 'Error creating user: $error';
  }

  @override
  String get noNetworkConnection =>
      'No network connection. Please connect to WiFi or mobile data.';

  @override
  String get storagePermissionRequiredFtp =>
      'Storage permission required to start FTP server';

  @override
  String get ipAddressNotFound =>
      'Device IP address not found. Please check your network connection.';

  @override
  String get serverStartFailedPortInUse =>
      'Failed to start FTP/FTPS server. The server might already be running or the port is in use.';

  @override
  String serverPairStarted(Object mode) {
    return '$mode Server pair started successfully';
  }

  @override
  String get serverPairStopped => 'Server pair stopped';

  @override
  String get gettingNetworkInfo => 'Getting network information...';

  @override
  String get startingFtpServer => 'Starting FTP server...';

  @override
  String get switchToSecureMode => 'Switch to Secure Mode?';

  @override
  String get switchToStandardMode => 'Switch to Standard Mode?';

  @override
  String get secureModeWarning =>
      'Current standard services (FTP & HTTP) will be stopped before starting secure services (FTPS & HTTPS).';

  @override
  String get standardModeWarning =>
      'Current secure services (FTPS & HTTPS) will be stopped before starting standard services (FTP & HTTP).';

  @override
  String activeConnectionsWarning(Object count) {
    return '$count active connection(s) will be disconnected immediately.';
  }

  @override
  String urlCopied(Object label) {
    return '$label URL copied';
  }

  @override
  String get clearAllFilters => 'Clear all filters';

  @override
  String get noRolesYet => 'No Roles Yet';

  @override
  String get restoreDefaults => 'Restore Defaults';

  @override
  String get deleteRole => 'Delete Role';

  @override
  String get selectRole => 'Select Role';

  @override
  String get createUser => 'Create User';

  @override
  String get saveChanges => 'Save Changes';

  @override
  String get defaultRolesRestored => 'Default roles restored';

  @override
  String copiedToClipboard(Object item) {
    return '$item copied to clipboard';
  }

  @override
  String errorLoadingUsers(Object error) {
    return 'Error loading users: $error';
  }

  @override
  String userDeleted(Object username) {
    return 'User \"$username\" deleted';
  }

  @override
  String errorDeletingUser(Object error) {
    return 'Error deleting user: $error';
  }

  @override
  String errorCreatingRole(Object error) {
    return 'Error creating role: $error';
  }

  @override
  String errorUpdatingRole(Object error) {
    return 'Error updating role: $error';
  }

  @override
  String cannotDeleteRoleUsed(Object count) {
    return 'Cannot delete: role is used by $count user(s)';
  }

  @override
  String roleDeleted(Object roleName) {
    return 'Role \"$roleName\" deleted';
  }

  @override
  String errorDeletingRole(Object error) {
    return 'Error deleting role: $error';
  }

  @override
  String errorString(Object error) {
    return 'Error: $error';
  }

  @override
  String permissionsCountAndDesc(Object count, Object description) {
    return '$count permissions — $description';
  }

  @override
  String get navServer => 'Server';

  @override
  String get navUsers => 'Users';

  @override
  String get navLogs => 'Logs';

  @override
  String get navSettings => 'Settings';

  @override
  String get roles => 'Roles';

  @override
  String get users => 'Users';

  @override
  String get noUsersYet => 'No Users Yet';

  @override
  String get addFirstUserSubtitle => 'Add your first FTP user to get started';

  @override
  String get noResults => 'No Results';

  @override
  String noUsersMatch(Object query) {
    return 'No users match \"$query\"';
  }

  @override
  String userCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count users',
      one: '1 user',
    );
    return '$_temp0';
  }

  @override
  String usersOfTotal(Object filtered, Object total) {
    return '$filtered of $total users';
  }

  @override
  String activeStatus(Object count) {
    return 'Active $count';
  }

  @override
  String get noRole => 'No Role';

  @override
  String get unknownRole => 'Unknown Role';

  @override
  String get created => 'Created';

  @override
  String get accessPath => 'Access Path';

  @override
  String get notSet => 'Not set';

  @override
  String get roleDetails => 'Role Details';

  @override
  String get enterRoleNameHint => 'e.g. Content Manager';

  @override
  String get roleNameRequired => 'Role name is required';

  @override
  String get atLeast3Characters => 'At least 3 characters required';

  @override
  String get maximum50Characters => 'Maximum 50 characters allowed';

  @override
  String get descriptionOptional => 'Description (Optional)';

  @override
  String get whatThisRoleIsFor => 'What this role is for';

  @override
  String get appearance => 'Appearance';

  @override
  String priorityLabel(Object priority) {
    return 'Priority: $priority';
  }

  @override
  String rolesCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count roles',
      one: '1 role',
    );
    return '$_temp0';
  }

  @override
  String get createRolesSubtitle =>
      'Create roles to define permissions for users';

  @override
  String deleteRoleConfirm(Object roleName) {
    return 'Delete \"$roleName\"? Users with this role will lose their permissions.';
  }

  @override
  String get initialSetupTitle => 'Create Administrator Account';

  @override
  String get initialSetupSubtitle =>
      'Set up a secure administrator username and password before starting the server.';

  @override
  String get adminUsername => 'Administrator Username';

  @override
  String get confirmPassword => 'Confirm Password';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get passwordMinLength => 'Password must be at least 6 characters';

  @override
  String get usernameMinLength => 'Username must be at least 3 characters';

  @override
  String get createAdminAndContinue => 'Create Account & Continue';
}
