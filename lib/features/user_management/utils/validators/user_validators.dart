/// User validation utilities
class UserValidators {
  static String? validateUsername(String? value) {
    if (value == null || value.isEmpty) {
      return 'Username is required';
    }
    if (value.length < 3) {
      return 'Username must be at least 3 characters';
    }
    if (value.length > 20) {
      return 'Username must be less than 20 characters';
    }
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value)) {
      return 'Username can only contain letters, numbers, and underscores';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    if (value.length > 50) {
      return 'Password must be less than 50 characters';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(value)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  static String? validateRootPath(String? value) {
    if (value == null || value.isEmpty) {
      return 'Root path is required';
    }
    if (!value.startsWith('/')) {
      return 'Root path must start with /';
    }
    return null;
  }

  static String? validateMaxConnections(String? value) {
    if (value == null || value.isEmpty) {
      return 'Max connections is required';
    }
    final intValue = int.tryParse(value);
    if (intValue == null) {
      return 'Please enter a valid number';
    }
    if (intValue < 1) {
      return 'Max connections must be at least 1';
    }
    if (intValue > 100) {
      return 'Max connections must be less than 100';
    }
    return null;
  }

  static String? validateMaxFileSize(String? value) {
    if (value == null || value.isEmpty) {
      return 'Max file size is required';
    }
    final intValue = int.tryParse(value);
    if (intValue == null) {
      return 'Please enter a valid number';
    }
    if (intValue < 1) {
      return 'Max file size must be at least 1 MB';
    }
    if (intValue > 10000) {
      return 'Max file size must be less than 10000 MB';
    }
    return null;
  }
}
