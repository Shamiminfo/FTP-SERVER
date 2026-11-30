import 'package:equatable/equatable.dart';
import '../../models/user_model.dart';

/// Base class for all user-related events
abstract class UserEvent extends Equatable {
  const UserEvent();

  @override
  List<Object?> get props => [];
}

/// Event to load all users
class LoadUsers extends UserEvent {
  const LoadUsers();
}

/// Event to create a new user
class CreateUser extends UserEvent {
  final String username;
  final String password;
  final String email;
  final String? customRoleId;
  final String? rootPath;
  final int? maxConnections;
  final int? maxFileSize;
  final List<String>? permissions;

  const CreateUser({
    required this.username,
    required this.password,
    required this.email,
    this.customRoleId,
    this.rootPath,
    this.maxConnections,
    this.maxFileSize,
    this.permissions,
  });

  @override
  List<Object?> get props => [
    username,
    password,
    email,
    customRoleId,
    rootPath,
    maxConnections,
    maxFileSize,
    permissions,
  ];
}

/// Event to update an existing user
class UpdateUser extends UserEvent {
  final UserModel user;

  const UpdateUser(this.user);

  @override
  List<Object?> get props => [user];
}

/// Event to delete a user
class DeleteUser extends UserEvent {
  final String userId;

  const DeleteUser(this.userId);

  @override
  List<Object?> get props => [userId];
}

/// Event to authenticate a user
class AuthenticateUser extends UserEvent {
  final String username;
  final String password;

  const AuthenticateUser({required this.username, required this.password});

  @override
  List<Object?> get props => [username, password];
}

/// Event to logout current user
class LogoutUser extends UserEvent {
  const LogoutUser();
}

/// Event to change user password
class ChangeUserPassword extends UserEvent {
  final String userId;
  final String oldPassword;
  final String newPassword;

  const ChangeUserPassword({
    required this.userId,
    required this.oldPassword,
    required this.newPassword,
  });

  @override
  List<Object?> get props => [userId, oldPassword, newPassword];
}

/// Event to reset user password (admin only)
class ResetUserPassword extends UserEvent {
  final String userId;
  final String newPassword;

  const ResetUserPassword({required this.userId, required this.newPassword});

  @override
  List<Object?> get props => [userId, newPassword];
}

/// Event to toggle user active status
class ToggleUserStatus extends UserEvent {
  final String userId;

  const ToggleUserStatus(this.userId);

  @override
  List<Object?> get props => [userId];
}

/// Event to get user statistics
class GetUserStats extends UserEvent {
  const GetUserStats();
}
