import 'package:flutter_bloc/flutter_bloc.dart';
import '../events/server_events.dart';
import '../states/server_states.dart';
import '../../services/ftp_service.dart';
import '../../services/ftp_settings_service.dart';

/// BLoC for managing server-related operations
class ServerBloc extends Bloc<ServerEvent, ServerState> {
  final FtpService _ftpService;
  final FtpSettingsService _ftpSettingsService;

  ServerBloc(this._ftpService, this._ftpSettingsService)
    : super(const ServerInitial()) {
    // Register event handlers
    on<StartServer>(_onStartServer);
    on<StopServer>(_onStopServer);
    on<RestartServer>(_onRestartServer);
    on<GetServerStatus>(_onGetServerStatus);
    on<GetServerInfo>(_onGetServerInfo);
    on<UpdateServerSettings>(_onUpdateServerSettings);
    on<GetServerLogs>(_onGetServerLogs);
    on<ClearServerLogs>(_onClearServerLogs);
  }

  /// Handle starting the server
  Future<void> _onStartServer(
    StartServer event,
    Emitter<ServerState> emit,
  ) async {
    emit(const ServerStarting());
    try {
      final result = await _ftpService.startServer();
      if (result['success'] == true) {
        emit(
          ServerRunning(
            serverAddress: result['address'] ?? 'Unknown',
            port: result['port'] ?? 21,
            status: 'Running',
          ),
        );
      } else {
        emit(ServerError(result['error'] ?? 'Failed to start server'));
      }
    } catch (e) {
      emit(ServerError('Failed to start server: ${e.toString()}'));
    }
  }

  /// Handle stopping the server
  Future<void> _onStopServer(
    StopServer event,
    Emitter<ServerState> emit,
  ) async {
    emit(const ServerStopping());
    try {
      final result = await _ftpService.stopServer();
      if (result['success'] == true) {
        emit(const ServerStopped());
      } else {
        emit(ServerError(result['error'] ?? 'Failed to stop server'));
      }
    } catch (e) {
      emit(ServerError('Failed to stop server: ${e.toString()}'));
    }
  }

  /// Handle restarting the server
  Future<void> _onRestartServer(
    RestartServer event,
    Emitter<ServerState> emit,
  ) async {
    emit(const ServerRestarting());
    try {
      // First stop the server
      await _ftpService.stopServer();

      // Then start it again
      final result = await _ftpService.startServer();
      if (result['success'] == true) {
        emit(
          ServerRunning(
            serverAddress: result['address'] ?? 'Unknown',
            port: result['port'] ?? 21,
            status: 'Running',
          ),
        );
      } else {
        emit(ServerError(result['error'] ?? 'Failed to restart server'));
      }
    } catch (e) {
      emit(ServerError('Failed to restart server: ${e.toString()}'));
    }
  }

  /// Handle getting server status
  Future<void> _onGetServerStatus(
    GetServerStatus event,
    Emitter<ServerState> emit,
  ) async {
    emit(const ServerLoading());
    try {
      final isRunning = await _ftpService.isServerRunning();
      if (isRunning) {
        final serverInfo = await _ftpService.getServerInfo();
        emit(
          ServerRunning(
            serverAddress: serverInfo['address'] ?? 'Unknown',
            port: serverInfo['port'] ?? 21,
            status: 'Running',
          ),
        );
      } else {
        emit(const ServerStopped());
      }
    } catch (e) {
      emit(ServerError('Failed to get server status: ${e.toString()}'));
    }
  }

  /// Handle getting server information
  Future<void> _onGetServerInfo(
    GetServerInfo event,
    Emitter<ServerState> emit,
  ) async {
    emit(const ServerLoading());
    try {
      final serverInfo = await _ftpService.getServerInfo();
      emit(ServerInfoLoaded(serverInfo));
    } catch (e) {
      emit(ServerError('Failed to get server info: ${e.toString()}'));
    }
  }

  /// Handle updating server settings
  Future<void> _onUpdateServerSettings(
    UpdateServerSettings event,
    Emitter<ServerState> emit,
  ) async {
    emit(const ServerLoading());
    try {
      await _ftpSettingsService.updateSettingsFromMap(event.settings);
      emit(ServerSettingsUpdated(event.settings));
    } catch (e) {
      emit(ServerError('Failed to update server settings: ${e.toString()}'));
    }
  }

  /// Handle getting server logs
  Future<void> _onGetServerLogs(
    GetServerLogs event,
    Emitter<ServerState> emit,
  ) async {
    emit(const ServerLoading());
    try {
      final logs = await _ftpService.getServerLogs();
      emit(ServerLogsLoaded(logs));
    } catch (e) {
      emit(ServerError('Failed to get server logs: ${e.toString()}'));
    }
  }

  /// Handle clearing server logs
  Future<void> _onClearServerLogs(
    ClearServerLogs event,
    Emitter<ServerState> emit,
  ) async {
    emit(const ServerLoading());
    try {
      await _ftpService.clearServerLogs();
      emit(const ServerLogsCleared());
    } catch (e) {
      emit(ServerError('Failed to clear server logs: ${e.toString()}'));
    }
  }
}
