import 'dart:convert';

class CustomRole {
  final String id;
  final String name;
  final String description;
  final List<String> permissions;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool isActive;
  final String color; // For UI display
  final int priority; // For sorting (higher = more important)

  CustomRole({
    required this.id,
    required this.name,
    required this.description,
    required this.permissions,
    required this.createdAt,
    this.updatedAt,
    this.isActive = true,
    this.color = '#2196F3', // Default blue color
    this.priority = 0,
  });

  factory CustomRole.fromJson(Map<String, dynamic> json) {
    return CustomRole(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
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
      isActive: json['isActive'] is bool
          ? json['isActive']
          : (json['is_active'] == 1 || json['is_active'] == true),
      color: (json['color'] ?? '#2196F3') as String,
      priority: (json['priority'] ?? 0) as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'permissions': permissions,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'isActive': isActive,
      'color': color,
      'priority': priority,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'permissions': jsonEncode(permissions),
      'color': color,
      'priority': priority,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  factory CustomRole.fromMap(Map<String, dynamic> map) {
    return CustomRole.fromJson(map);
  }

  CustomRole copyWith({
    String? id,
    String? name,
    String? description,
    List<String>? permissions,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isActive,
    String? color,
    int? priority,
  }) {
    return CustomRole(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      permissions: permissions ?? this.permissions,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
      color: color ?? this.color,
      priority: priority ?? this.priority,
    );
  }

  bool hasPermission(String permission) {
    return permissions.contains(permission);
  }

  String get displayName => name;
  String get permissionCount => '${permissions.length} permissions';
}

// Predefined role templates
class RoleTemplate {
  final String name;
  final String description;
  final List<String> permissions;
  final String color;
  final int priority;

  const RoleTemplate({
    required this.name,
    required this.description,
    required this.permissions,
    required this.color,
    required this.priority,
  });

  static const List<RoleTemplate> defaultTemplates = [
    RoleTemplate(
      name: 'Super Admin',
      description: 'Full system access with all permissions',
      permissions: [
        'View Directory',
        'Download',
        'Upload',
        'Create Folder',
        'Rename',
        'Delete',
      ],
      color: '#F44336',
      priority: 100,
    ),
    RoleTemplate(
      name: 'File Manager',
      description: 'Full access to file operations',
      permissions: [
        'View Directory',
        'Download',
        'Upload',
        'Create Folder',
        'Rename',
        'Delete',
      ],
      color: '#2196F3',
      priority: 70,
    ),
    RoleTemplate(
      name: 'Read Only',
      description: 'Read-only access to files',
      permissions: ['View Directory', 'Download'],
      color: '#4CAF50',
      priority: 30,
    ),
    RoleTemplate(
      name: 'Guest',
      description: 'Limited access for guests',
      permissions: ['View Directory', 'Download'],
      color: '#FF9800',
      priority: 10,
    ),
  ];
}
