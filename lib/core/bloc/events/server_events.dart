import 'package:equatable/equatable.dart';

/// Base class for all server-related events
abstract class ServerEvent extends Equatable {
  const ServerEvent();

  @override
  List<Object?> get props => [];
}

/// Event to start the FTP server
class StartServer extends ServerEvent {
  const StartServer();
}

/// Event to stop the FTP server
class StopServer extends ServerEvent {
  const StopServer();
}

/// Event to restart the FTP server
class RestartServer extends ServerEvent {
  const RestartServer();
}

/// Event to get server status
class GetServerStatus extends ServerEvent {
  const GetServerStatus();
}

/// Event to get server information
class GetServerInfo extends ServerEvent {
  const GetServerInfo();
}

/// Event to update server settings
class UpdateServerSettings extends ServerEvent {
  final Map<String, dynamic> settings;

  const UpdateServerSettings(this.settings);

  @override
  List<Object?> get props => [settings];
}

/// Event to get server logs
class GetServerLogs extends ServerEvent {
  const GetServerLogs();
}

/// Event to clear server logs
class ClearServerLogs extends ServerEvent {
  const ClearServerLogs();
}
