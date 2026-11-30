import 'package:flutter_bloc/flutter_bloc.dart';
import '../events/user_events.dart';
import '../states/user_states.dart';
import '../../services/user_management_service.dart';

/// BLoC for managing user-related operations
class UserBloc extends Bloc<UserEvent, UserState> {
  final UserManagementService _userService;

  UserBloc(this._userService) : super(const UserInitial()) {
    // Register event handlers
    on<LoadUsers>(_onLoadUsers);
    on<CreateUser>(_onCreateUser);
    on<UpdateUser>(_onUpdateUser);
    on<DeleteUser>(_onDeleteUser);
    on<AuthenticateUser>(_onAuthenticateUser);
    on<LogoutUser>(_onLogoutUser);
    on<ChangeUserPassword>(_onChangeUserPassword);
    on<ResetUserPassword>(_onResetUserPassword);
    on<ToggleUserStatus>(_onToggleUserStatus);
    on<GetUserStats>(_onGetUserStats);
  }

  /// Handle loading users
  Future<void> _onLoadUsers(LoadUsers event, Emitter<UserState> emit) async {
    emit(const UserLoading());
    try {
      await _userService.initialize();
      final users = _userService.users;
      final currentUser = _userService.currentUser;
      emit(UserLoaded(users: users, currentUser: currentUser));
    } catch (e) {
      emit(UserError('Failed to load users: ${e.toString()}'));
    }
  }

  /// Handle creating a new user
  Future<void> _onCreateUser(CreateUser event, Emitter<UserState> emit) async {
    emit(const UserLoading());
    try {
      final newUser = await _userService.createUser(
        username: event.username,
        password: event.password,
        email: event.email,
        customRoleId: event.customRoleId,
        rootPath: event.rootPath,
        maxConnections: event.maxConnections,
        maxFileSize: event.maxFileSize,
        permissions: event.permissions,
      );
      emit(UserCreated(newUser));

      // Reload users to get updated list
      add(const LoadUsers());
    } catch (e) {
      emit(UserError('Failed to create user: ${e.toString()}'));
    }
  }

  /// Handle updating a user
  Future<void> _onUpdateUser(UpdateUser event, Emitter<UserState> emit) async {
    emit(const UserLoading());
    try {
      final updatedUser = await _userService.updateUser(event.user);
      emit(UserUpdated(updatedUser));

      // Reload users to get updated list
      add(const LoadUsers());
    } catch (e) {
      emit(UserError('Failed to update user: ${e.toString()}'));
    }
  }

  /// Handle deleting a user
  Future<void> _onDeleteUser(DeleteUser event, Emitter<UserState> emit) async {
    emit(const UserLoading());
    try {
      await _userService.deleteUser(event.userId);
      emit(UserDeleted(event.userId));

      // Reload users to get updated list
      add(const LoadUsers());
    } catch (e) {
      emit(UserError('Failed to delete user: ${e.toString()}'));
    }
  }

  /// Handle user authentication
  Future<void> _onAuthenticateUser(
    AuthenticateUser event,
    Emitter<UserState> emit,
  ) async {
    emit(const UserLoading());
    try {
      final user = await _userService.authenticate(
        event.username,
        event.password,
      );
      if (user != null) {
        emit(UserAuthenticated(user));

        // Reload users to get updated list
        add(const LoadUsers());
      } else {
        emit(const UserError('Invalid username or password'));
      }
    } catch (e) {
      emit(UserError('Authentication failed: ${e.toString()}'));
    }
  }

  /// Handle user logout
  Future<void> _onLogoutUser(LogoutUser event, Emitter<UserState> emit) async {
    emit(const UserLoading());
    try {
      await _userService.logout();
      emit(const UserLoggedOut());

      // Reload users to get updated list
      add(const LoadUsers());
    } catch (e) {
      emit(UserError('Logout failed: ${e.toString()}'));
    }
  }

  /// Handle changing user password
  Future<void> _onChangeUserPassword(
    ChangeUserPassword event,
    Emitter<UserState> emit,
  ) async {
    emit(const UserLoading());
    try {
      await _userService.changePassword(
        event.userId,
        event.oldPassword,
        event.newPassword,
      );
      emit(UserPasswordChanged(event.userId));

      // Reload users to get updated list
      add(const LoadUsers());
    } catch (e) {
      emit(UserError('Failed to change password: ${e.toString()}'));
    }
  }

  /// Handle resetting user password
  Future<void> _onResetUserPassword(
    ResetUserPassword event,
    Emitter<UserState> emit,
  ) async {
    emit(const UserLoading());
    try {
      await _userService.resetPassword(event.userId, event.newPassword);
      emit(UserPasswordReset(event.userId));

      // Reload users to get updated list
      add(const LoadUsers());
    } catch (e) {
      emit(UserError('Failed to reset password: ${e.toString()}'));
    }
  }

  /// Handle toggling user status
  Future<void> _onToggleUserStatus(
    ToggleUserStatus event,
    Emitter<UserState> emit,
  ) async {
    emit(const UserLoading());
    try {
      final user = _userService.getUserById(event.userId);
      if (user != null) {
        await _userService.toggleUserStatus(event.userId);
        emit(UserStatusToggled(userId: event.userId, isActive: !user.isActive));

        // Reload users to get updated list
        add(const LoadUsers());
      } else {
        emit(const UserError('User not found'));
      }
    } catch (e) {
      emit(UserError('Failed to toggle user status: ${e.toString()}'));
    }
  }

  /// Handle getting user statistics
  Future<void> _onGetUserStats(
    GetUserStats event,
    Emitter<UserState> emit,
  ) async {
    emit(const UserLoading());
    try {
      final stats = _userService.getUserStats();
      emit(UserStatsLoaded(stats));
    } catch (e) {
      emit(UserError('Failed to get user statistics: ${e.toString()}'));
    }
  }
}
