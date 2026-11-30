import 'package:flutter/material.dart';

/// Base ViewModel class that provides common functionality for all ViewModels
abstract class BaseViewModel extends ChangeNotifier {
  bool _isLoading = false;
  String? _error;
  String? _successMessage;

  /// Loading state
  bool get isLoading => _isLoading;

  /// Error message
  String? get error => _error;

  /// Success message
  String? get successMessage => _successMessage;

  /// Check if there's an error
  bool get hasError => _error != null;

  /// Check if there's a success message
  bool get hasSuccessMessage => _successMessage != null;

  /// Set loading state
  void setLoading(bool loading) {
    if (_isLoading != loading) {
      _isLoading = loading;
      notifyListeners();
    }
  }

  /// Set error message
  void setError(String? error) {
    if (_error != error) {
      _error = error;
      _successMessage = null; // Clear success message when error occurs
      notifyListeners();
    }
  }

  /// Set success message
  void setSuccessMessage(String? message) {
    if (_successMessage != message) {
      _successMessage = message;
      _error = null; // Clear error when success occurs
      notifyListeners();
    }
  }

  /// Clear all messages (error and success)
  void clearMessages() {
    if (_error != null || _successMessage != null) {
      _error = null;
      _successMessage = null;
      notifyListeners();
    }
  }

  /// Clear only error message
  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  /// Clear only success message
  void clearSuccessMessage() {
    if (_successMessage != null) {
      _successMessage = null;
      notifyListeners();
    }
  }

  /// Dispose method to clean up resources
  @override
  void dispose() {
    super.dispose();
  }
}
