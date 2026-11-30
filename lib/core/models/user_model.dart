import 'dart:convert';

class UserModel {
  final String id;
  final String username;
  final String password; // Holds password hash (or plaintext during migration)
  final String? passwordSalt; // Cryptographic salt used for hashing
  final String email;
  final String? customRoleId; // Reference to custom role from database
  final List<String> permissions;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? lastLogin;
  final bool isActive;
  final String? rootPath; // Custom root path for user
  final int maxConnections;
  final int maxFileSize; // in MB

  UserModel({
    required this.id,
    required this.username,
    required this.password,
    this.passwordSalt,
    required this.email,
    this.customRoleId,
    required this.permissions,
    required this.createdAt,
    this.updatedAt,
    this.lastLogin,
    this.isActive = true,
    this.rootPath,
    this.maxConnections = 5,
    this.maxFileSize = 100, // 100MB default
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      username: json['username'] as String,
      password: (json['password'] ?? json['password_hash'] ?? '') as String,
      passwordSalt: (json['passwordSalt'] ?? json['password_salt']) as String?,
      email: (json['email'] ?? '') as String,
      customRoleId: (json['customRoleId'] ?? json['role_id']) as String?,
      permissions: json['permissions'] is String
          ? List<String>.from(jsonDecode(json['permissions']))
          : (json['permissions'] as List? ?? []).cast<String>(),
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : (json['created_at'] != null
                ? DateTime.parse(json['created_at'])
                : DateTime.now()),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : (json['updated_at'] != null
                ? DateTime.parse(json['updated_at'])
                : null),
      lastLogin: json['lastLogin'] != null
          ? DateTime.parse(json['lastLogin'])
          : (json['last_login'] != null
                ? DateTime.parse(json['last_login'])
                : null),
      isActive: json['isActive'] is bool
          ? json['isActive']
          : (json['is_active'] == 1 || json['is_active'] == true),
      rootPath: (json['rootPath'] ?? json['root_path']) as String?,
      maxConnections:
          (json['maxConnections'] ?? json['max_connections'] ?? 5) as int,
      maxFileSize: (json['maxFileSize'] ?? json['max_file_size'] ?? 100) as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'password': password,
      'passwordSalt': passwordSalt,
      'email': email,
      'customRoleId': customRoleId,
      'permissions': permissions,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'lastLogin': lastLogin?.toIso8601String(),
      'isActive': isActive,
      'rootPath': rootPath,
      'maxConnections': maxConnections,
      'maxFileSize': maxFileSize,
    };
  }

  /// SQLite DB map conversion
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'password_hash': password,
      'password_salt': passwordSalt,
      'role_id': customRoleId,
      'permissions': jsonEncode(permissions),
      'root_path': rootPath ?? '/storage/emulated/0',
      'max_connections': maxConnections,
      'max_file_size': maxFileSize,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'last_login': lastLogin?.toIso8601String(),
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel.fromJson(map);
  }

  UserModel copyWith({
    String? id,
    String? username,
    String? password,
    String? passwordSalt,
    String? email,
    String? customRoleId,
    List<String>? permissions,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? lastLogin,
    bool? isActive,
    String? rootPath,
    int? maxConnections,
    int? maxFileSize,
  }) {
    return UserModel(
      id: id ?? this.id,
      username: username ?? this.username,
      password: password ?? this.password,
      passwordSalt: passwordSalt ?? this.passwordSalt,
      email: email ?? this.email,
      customRoleId: customRoleId ?? this.customRoleId,
      permissions: permissions ?? this.permissions,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastLogin: lastLogin ?? this.lastLogin,
      isActive: isActive ?? this.isActive,
      rootPath: rootPath ?? this.rootPath,
      maxConnections: maxConnections ?? this.maxConnections,
      maxFileSize: maxFileSize ?? this.maxFileSize,
    );
  }

  bool hasPermission(String permission) {
    return permissions.contains(permission);
  }

  bool canAccessPath(String path) {
    if (rootPath == null) return true;
    return path.startsWith(rootPath!);
  }

  @override
  String toString() {
    return 'UserModel(id: $id, username: $username, email: $email, isActive: $isActive)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
