import 'package:equatable/equatable.dart';
import '../../models/user_model.dart';

/// Base class for all user-related states
abstract class UserState extends Equatable {
  const UserState();

  @override
  List<Object?> get props => [];
}

/// Initial state when the app starts
class UserInitial extends UserState {
  const UserInitial();
}

/// Loading state when performing user operations
class UserLoading extends UserState {
  const UserLoading();
}

/// State when users are successfully loaded
class UserLoaded extends UserState {
  final List<UserModel> users;
  final UserModel? currentUser;

  const UserLoaded({required this.users, this.currentUser});

  @override
  List<Object?> get props => [users, currentUser];
}

/// State when user authentication is successful
class UserAuthenticated extends UserState {
  final UserModel user;

  const UserAuthenticated(this.user);

  @override
  List<Object?> get props => [user];
}

/// State when user is logged out
class UserLoggedOut extends UserState {
  const UserLoggedOut();
}

/// State when user is successfully created
class UserCreated extends UserState {
  final UserModel user;

  const UserCreated(this.user);

  @override
  List<Object?> get props => [user];
}

/// State when user is successfully updated
class UserUpdated extends UserState {
  final UserModel user;

  const UserUpdated(this.user);

  @override
  List<Object?> get props => [user];
}

/// State when user is successfully deleted
class UserDeleted extends UserState {
  final String userId;

  const UserDeleted(this.userId);

  @override
  List<Object?> get props => [userId];
}

/// State when user password is successfully changed
class UserPasswordChanged extends UserState {
  final String userId;

  const UserPasswordChanged(this.userId);

  @override
  List<Object?> get props => [userId];
}

/// State when user password is successfully reset
class UserPasswordReset extends UserState {
  final String userId;

  const UserPasswordReset(this.userId);

  @override
  List<Object?> get props => [userId];
}

/// State when user status is successfully toggled
class UserStatusToggled extends UserState {
  final String userId;
  final bool isActive;

  const UserStatusToggled({required this.userId, required this.isActive});

  @override
  List<Object?> get props => [userId, isActive];
}

/// State when user statistics are loaded
class UserStatsLoaded extends UserState {
  final Map<String, dynamic> stats;

  const UserStatsLoaded(this.stats);

  @override
  List<Object?> get props => [stats];
}

/// Error state when user operations fail
class UserError extends UserState {
  final String message;

  const UserError(this.message);

  @override
  List<Object?> get props => [message];
}
