import '../bloc/blocs/user_bloc.dart';
import '../bloc/events/user_events.dart';
import '../bloc/states/user_states.dart';
import '../models/user_model.dart';
import 'base_viewmodel.dart';

/// ViewModel for User Management functionality
class UserManagementViewModel extends BaseViewModel {
  final UserBloc _userBloc;

  List<UserModel> _users = [];
  UserModel? _currentUser;
  Map<String, dynamic>? _userStats;

  UserManagementViewModel(this._userBloc) {
    // Listen to BLoC state changes
    _userBloc.stream.listen(_handleStateChange);
  }

  /// Get list of users
  List<UserModel> get users => List.unmodifiable(_users);

  /// Get current user
  UserModel? get currentUser => _currentUser;

  /// Get user statistics
  Map<String, dynamic>? get userStats => _userStats;

  /// Handle BLoC state changes
  void _handleStateChange(UserState state) {
    if (state is UserLoading) {
      setLoading(true);
      clearMessages();
    } else if (state is UserLoaded) {
      setLoading(false);
      _users = state.users;
      _currentUser = state.currentUser;
      notifyListeners();
    } else if (state is UserCreated) {
      setLoading(false);
      setSuccessMessage('User created successfully');
      _users = _userBloc.state is UserLoaded
          ? (_userBloc.state as UserLoaded).users
          : _users;
      notifyListeners();
    } else if (state is UserUpdated) {
      setLoading(false);
      setSuccessMessage('User updated successfully');
      _users = _userBloc.state is UserLoaded
          ? (_userBloc.state as UserLoaded).users
          : _users;
      notifyListeners();
    } else if (state is UserDeleted) {
      setLoading(false);
      setSuccessMessage('User deleted successfully');
      _users = _userBloc.state is UserLoaded
          ? (_userBloc.state as UserLoaded).users
          : _users;
      notifyListeners();
    } else if (state is UserAuthenticated) {
      setLoading(false);
      setSuccessMessage('User authenticated successfully');
      _currentUser = state.user;
      notifyListeners();
    } else if (state is UserLoggedOut) {
      setLoading(false);
      setSuccessMessage('User logged out successfully');
      _currentUser = null;
      notifyListeners();
    } else if (state is UserPasswordChanged) {
      setLoading(false);
      setSuccessMessage('Password changed successfully');
    } else if (state is UserPasswordReset) {
      setLoading(false);
      setSuccessMessage('Password reset successfully');
    } else if (state is UserStatusToggled) {
      setLoading(false);
      setSuccessMessage('User status updated successfully');
      _users = _userBloc.state is UserLoaded
          ? (_userBloc.state as UserLoaded).users
          : _users;
      notifyListeners();
    } else if (state is UserStatsLoaded) {
      setLoading(false);
      _userStats = state.stats;
      notifyListeners();
    } else if (state is UserError) {
      setLoading(false);
      setError(state.message);
    }
  }

  /// Load all users
  void loadUsers() {
    _userBloc.add(const LoadUsers());
  }

  /// Create a new user
  void createUser({
    required String username,
    required String password,
    required String email,
    String? customRoleId,
    String? rootPath,
    int? maxConnections,
    int? maxFileSize,
    List<String>? permissions,
  }) {
    _userBloc.add(
      CreateUser(
        username: username,
        password: password,
        email: email,
        customRoleId: customRoleId,
        rootPath: rootPath,
        maxConnections: maxConnections,
        maxFileSize: maxFileSize,
        permissions: permissions,
      ),
    );
  }

  /// Update an existing user
  void updateUser(UserModel user) {
    _userBloc.add(UpdateUser(user));
  }

  /// Delete a user
  void deleteUser(String userId) {
    _userBloc.add(DeleteUser(userId));
  }

  /// Authenticate a user
  void authenticateUser(String username, String password) {
    _userBloc.add(AuthenticateUser(username: username, password: password));
  }

  /// Logout current user
  void logoutUser() {
    _userBloc.add(const LogoutUser());
  }

  /// Change user password
  void changeUserPassword(
    String userId,
    String oldPassword,
    String newPassword,
  ) {
    _userBloc.add(
      ChangeUserPassword(
        userId: userId,
        oldPassword: oldPassword,
        newPassword: newPassword,
      ),
    );
  }

  /// Reset user password (admin only)
  void resetUserPassword(String userId, String newPassword) {
    _userBloc.add(ResetUserPassword(userId: userId, newPassword: newPassword));
  }

  /// Toggle user active status
  void toggleUserStatus(String userId) {
    _userBloc.add(ToggleUserStatus(userId));
  }

  /// Get user statistics
  void getUserStats() {
    _userBloc.add(const GetUserStats());
  }

  /// Get user by ID
  UserModel? getUserById(String userId) {
    try {
      return _users.firstWhere((user) => user.id == userId);
    } catch (e) {
      return null;
    }
  }

  /// Get user by username
  UserModel? getUserByUsername(String username) {
    try {
      return _users.firstWhere((user) => user.username == username);
    } catch (e) {
      return null;
    }
  }

  /// Check if user has permission
  bool hasPermission(String permission) {
    return _currentUser?.hasPermission(permission) ?? false;
  }

  /// Check if user can access path
  bool canAccessPath(String path) {
    return _currentUser?.canAccessPath(path) ?? false;
  }

  /// Get user's root path
  String getUserRootPath() {
    return _currentUser?.rootPath ?? '/storage/emulated/0';
  }

  /// Get user's max connections
  int getUserMaxConnections() {
    return _currentUser?.maxConnections ?? 5;
  }

  /// Get user's max file size
  int getUserMaxFileSize() {
    return _currentUser?.maxFileSize ?? 100;
  }
}
