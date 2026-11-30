import 'package:equatable/equatable.dart';

/// Base class for all server-related states
abstract class ServerState extends Equatable {
  const ServerState();

  @override
  List<Object?> get props => [];
}

/// Initial state when the app starts
class ServerInitial extends ServerState {
  const ServerInitial();
}

/// Loading state when performing server operations
class ServerLoading extends ServerState {
  const ServerLoading();
}

/// State when server is running
class ServerRunning extends ServerState {
  final String serverAddress;
  final int port;
  final String status;

  const ServerRunning({
    required this.serverAddress,
    required this.port,
    required this.status,
  });

  @override
  List<Object?> get props => [serverAddress, port, status];
}

/// State when server is stopped
class ServerStopped extends ServerState {
  const ServerStopped();
}

/// State when server is starting
class ServerStarting extends ServerState {
  const ServerStarting();
}

/// State when server is stopping
class ServerStopping extends ServerState {
  const ServerStopping();
}

/// State when server is restarting
class ServerRestarting extends ServerState {
  const ServerRestarting();
}

/// State when server information is loaded
class ServerInfoLoaded extends ServerState {
  final Map<String, dynamic> serverInfo;

  const ServerInfoLoaded(this.serverInfo);

  @override
  List<Object?> get props => [serverInfo];
}

/// State when server settings are updated
class ServerSettingsUpdated extends ServerState {
  final Map<String, dynamic> settings;

  const ServerSettingsUpdated(this.settings);

  @override
  List<Object?> get props => [settings];
}

/// State when server logs are loaded
class ServerLogsLoaded extends ServerState {
  final List<String> logs;

  const ServerLogsLoaded(this.logs);

  @override
  List<Object?> get props => [logs];
}

/// State when server logs are cleared
class ServerLogsCleared extends ServerState {
  const ServerLogsCleared();
}

/// Error state when server operations fail
class ServerError extends ServerState {
  final String message;

  const ServerError(this.message);

  @override
  List<Object?> get props => [message];
}
