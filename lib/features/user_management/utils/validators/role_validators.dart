/// Role validation utilities
class RoleValidators {
  static String? validateRoleName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Role name is required';
    }
    if (value.length < 2) {
      return 'Role name must be at least 2 characters';
    }
    if (value.length > 30) {
      return 'Role name must be less than 30 characters';
    }
    if (!RegExp(r'^[a-zA-Z0-9\s]+$').hasMatch(value)) {
      return 'Role name can only contain letters, numbers, and spaces';
    }
    return null;
  }

  static String? validateRoleDescription(String? value) {
    if (value == null || value.isEmpty) {
      return 'Role description is required';
    }
    if (value.length < 5) {
      return 'Role description must be at least 5 characters';
    }
    if (value.length > 200) {
      return 'Role description must be less than 200 characters';
    }
    return null;
  }

  static String? validatePermissions(List<String>? permissions) {
    if (permissions == null || permissions.isEmpty) {
      return 'At least one permission is required';
    }
    return null;
  }

  static String? validateColor(String? value) {
    if (value == null || value.isEmpty) {
      return 'Color is required';
    }
    if (!RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(value)) {
      return 'Please enter a valid hex color (e.g., #FF5722)';
    }
    return null;
  }

  static String? validatePriority(String? value) {
    if (value == null || value.isEmpty) {
      return 'Priority is required';
    }
    final intValue = int.tryParse(value);
    if (intValue == null) {
      return 'Please enter a valid number';
    }
    if (intValue < 1) {
      return 'Priority must be at least 1';
    }
    if (intValue > 100) {
      return 'Priority must be less than 100';
    }
    return null;
  }
}
