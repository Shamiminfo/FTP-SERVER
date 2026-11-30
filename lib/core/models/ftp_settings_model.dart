class FtpSettingsModel {
  // Server Configuration
  final int port;
  final String rootPath;
  final int maxConnections;
  final int connectionTimeout;
  final bool enablePassiveMode;
  final bool enableActiveMode;

  // Security Settings
  final bool enableAuthentication;
  final bool enableBruteForceProtection;
  final int maxFailedAttempts;
  final int lockoutDuration; // in minutes
  final bool enableFileFiltering;
  final bool allowAnonymousAccess;

  // Logging Settings
  final bool enableLogging;
  final String logLevel; // DEBUG, INFO, WARN, ERROR
  final int maxLogFiles;
  final int maxLogSize; // in MB

  // Advanced Settings
  final bool enableSSL;
  final String sslCertificatePath;
  final String sslPrivateKeyPath;
  final bool enableCompression;
  final bool enableEncryption;
  final String encryptionKey;

  FtpSettingsModel({
    // Server Configuration
    this.port = 2121,
    this.rootPath = '/storage/emulated/0',
    this.maxConnections = 10,
    this.connectionTimeout = 30,
    this.enablePassiveMode = true,
    this.enableActiveMode = false,

    // Security Settings
    this.enableAuthentication = true,
    this.enableBruteForceProtection = true,
    this.maxFailedAttempts = 5,
    this.lockoutDuration = 15,
    this.enableFileFiltering = false,
    this.allowAnonymousAccess = false,

    // Logging Settings
    this.enableLogging = true,
    this.logLevel = 'INFO',
    this.maxLogFiles = 5,
    this.maxLogSize = 10,

    // Advanced Settings
    this.enableSSL = false,
    this.sslCertificatePath = '',
    this.sslPrivateKeyPath = '',
    this.enableCompression = false,
    this.enableEncryption = false,
    this.encryptionKey = '',
  });

  factory FtpSettingsModel.fromJson(Map<String, dynamic> json) {
    return FtpSettingsModel(
      // Server Configuration
      port: json['port'] ?? 2121,
      rootPath: json['rootPath'] ?? '/storage/emulated/0',
      maxConnections: json['maxConnections'] ?? 10,
      connectionTimeout: json['connectionTimeout'] ?? 30,
      enablePassiveMode: json['enablePassiveMode'] ?? true,
      enableActiveMode: json['enableActiveMode'] ?? false,

      // Security Settings
      enableAuthentication: json['enableAuthentication'] ?? true,
      enableBruteForceProtection: json['enableBruteForceProtection'] ?? true,
      maxFailedAttempts: json['maxFailedAttempts'] ?? 5,
      lockoutDuration: json['lockoutDuration'] ?? 15,
      enableFileFiltering: json['enableFileFiltering'] ?? false,
      allowAnonymousAccess: json['allowAnonymousAccess'] ?? false,

      // Logging Settings
      enableLogging: json['enableLogging'] ?? true,
      logLevel: json['logLevel'] ?? 'INFO',
      maxLogFiles: json['maxLogFiles'] ?? 5,
      maxLogSize: json['maxLogSize'] ?? 10,

      // Advanced Settings
      enableSSL: json['enableSSL'] ?? false,
      sslCertificatePath: json['sslCertificatePath'] ?? '',
      sslPrivateKeyPath: json['sslPrivateKeyPath'] ?? '',
      enableCompression: json['enableCompression'] ?? false,
      enableEncryption: json['enableEncryption'] ?? false,
      encryptionKey: json['encryptionKey'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      // Server Configuration
      'port': port,
      'rootPath': rootPath,
      'maxConnections': maxConnections,
      'connectionTimeout': connectionTimeout,
      'enablePassiveMode': enablePassiveMode,
      'enableActiveMode': enableActiveMode,

      // Security Settings
      'enableAuthentication': enableAuthentication,
      'enableBruteForceProtection': enableBruteForceProtection,
      'maxFailedAttempts': maxFailedAttempts,
      'lockoutDuration': lockoutDuration,
      'enableFileFiltering': enableFileFiltering,
      'allowAnonymousAccess': allowAnonymousAccess,

      // Logging Settings
      'enableLogging': enableLogging,
      'logLevel': logLevel,
      'maxLogFiles': maxLogFiles,
      'maxLogSize': maxLogSize,

      // Advanced Settings
      'enableSSL': enableSSL,
      'sslCertificatePath': sslCertificatePath,
      'sslPrivateKeyPath': sslPrivateKeyPath,
      'enableCompression': enableCompression,
      'enableEncryption': enableEncryption,
      'encryptionKey': encryptionKey,
    };
  }

  FtpSettingsModel copyWith({
    // Server Configuration
    int? port,
    String? rootPath,
    int? maxConnections,
    int? connectionTimeout,
    bool? enablePassiveMode,
    bool? enableActiveMode,

    // Security Settings
    bool? enableAuthentication,
    bool? enableBruteForceProtection,
    int? maxFailedAttempts,
    int? lockoutDuration,
    bool? enableFileFiltering,
    bool? allowAnonymousAccess,

    // Logging Settings
    bool? enableLogging,
    String? logLevel,
    int? maxLogFiles,
    int? maxLogSize,

    // Advanced Settings
    bool? enableSSL,
    String? sslCertificatePath,
    String? sslPrivateKeyPath,
    bool? enableCompression,
    bool? enableEncryption,
    String? encryptionKey,
  }) {
    return FtpSettingsModel(
      // Server Configuration
      port: port ?? this.port,
      rootPath: rootPath ?? this.rootPath,
      maxConnections: maxConnections ?? this.maxConnections,
      connectionTimeout: connectionTimeout ?? this.connectionTimeout,
      enablePassiveMode: enablePassiveMode ?? this.enablePassiveMode,
      enableActiveMode: enableActiveMode ?? this.enableActiveMode,

      // Security Settings
      enableAuthentication: enableAuthentication ?? this.enableAuthentication,
      enableBruteForceProtection:
          enableBruteForceProtection ?? this.enableBruteForceProtection,
      maxFailedAttempts: maxFailedAttempts ?? this.maxFailedAttempts,
      lockoutDuration: lockoutDuration ?? this.lockoutDuration,
      enableFileFiltering: enableFileFiltering ?? this.enableFileFiltering,
      allowAnonymousAccess: allowAnonymousAccess ?? this.allowAnonymousAccess,

      // Logging Settings
      enableLogging: enableLogging ?? this.enableLogging,
      logLevel: logLevel ?? this.logLevel,
      maxLogFiles: maxLogFiles ?? this.maxLogFiles,
      maxLogSize: maxLogSize ?? this.maxLogSize,

      // Advanced Settings
      enableSSL: enableSSL ?? this.enableSSL,
      sslCertificatePath: sslCertificatePath ?? this.sslCertificatePath,
      sslPrivateKeyPath: sslPrivateKeyPath ?? this.sslPrivateKeyPath,
      enableCompression: enableCompression ?? this.enableCompression,
      enableEncryption: enableEncryption ?? this.enableEncryption,
      encryptionKey: encryptionKey ?? this.encryptionKey,
    );
  }
}
