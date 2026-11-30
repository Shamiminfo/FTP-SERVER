import '../bloc/blocs/server_bloc.dart';
import '../bloc/events/server_events.dart';
import '../bloc/states/server_states.dart';
import 'base_viewmodel.dart';

/// ViewModel for Server functionality
class ServerViewModel extends BaseViewModel {
  final ServerBloc _serverBloc;

  bool _isServerRunning = false;
  String _serverAddress = '';
  int _serverPort = 21;
  String _serverStatus = 'Stopped';
  Map<String, dynamic>? _serverInfo;
  List<String> _serverLogs = [];

  ServerViewModel(this._serverBloc) {
    // Listen to BLoC state changes
    _serverBloc.stream.listen(_handleStateChange);
  }

  /// Get server running status
  bool get isServerRunning => _isServerRunning;

  /// Get server address
  String get serverAddress => _serverAddress;

  /// Get server port
  int get serverPort => _serverPort;

  /// Get server status
  String get serverStatus => _serverStatus;

  /// Get server information
  Map<String, dynamic>? get serverInfo => _serverInfo;

  /// Get server logs
  List<String> get serverLogs => List.unmodifiable(_serverLogs);

  /// Handle BLoC state changes
  void _handleStateChange(ServerState state) {
    if (state is ServerLoading) {
      setLoading(true);
      clearMessages();
    } else if (state is ServerRunning) {
      setLoading(false);
      _isServerRunning = true;
      _serverAddress = state.serverAddress;
      _serverPort = state.port;
      _serverStatus = state.status;
      setSuccessMessage('Server started successfully');
      notifyListeners();
    } else if (state is ServerStopped) {
      setLoading(false);
      _isServerRunning = false;
      _serverStatus = 'Stopped';
      setSuccessMessage('Server stopped successfully');
      notifyListeners();
    } else if (state is ServerStarting) {
      setLoading(true);
      _serverStatus = 'Starting...';
      notifyListeners();
    } else if (state is ServerStopping) {
      setLoading(true);
      _serverStatus = 'Stopping...';
      notifyListeners();
    } else if (state is ServerRestarting) {
      setLoading(true);
      _serverStatus = 'Restarting...';
      notifyListeners();
    } else if (state is ServerInfoLoaded) {
      setLoading(false);
      _serverInfo = state.serverInfo;
      notifyListeners();
    } else if (state is ServerSettingsUpdated) {
      setLoading(false);
      setSuccessMessage('Server settings updated successfully');
    } else if (state is ServerLogsLoaded) {
      setLoading(false);
      _serverLogs = state.logs;
      notifyListeners();
    } else if (state is ServerLogsCleared) {
      setLoading(false);
      setSuccessMessage('Server logs cleared successfully');
      _serverLogs = [];
      notifyListeners();
    } else if (state is ServerError) {
      setLoading(false);
      setError(state.message);
    }
  }

  /// Start the server
  void startServer() {
    _serverBloc.add(const StartServer());
  }

  /// Stop the server
  void stopServer() {
    _serverBloc.add(const StopServer());
  }

  /// Restart the server
  void restartServer() {
    _serverBloc.add(const RestartServer());
  }

  /// Get server status
  void getServerStatus() {
    _serverBloc.add(const GetServerStatus());
  }

  /// Get server information
  void getServerInfo() {
    _serverBloc.add(const GetServerInfo());
  }

  /// Update server settings
  void updateServerSettings(Map<String, dynamic> settings) {
    _serverBloc.add(UpdateServerSettings(settings));
  }

  /// Get server logs
  void getServerLogs() {
    _serverBloc.add(const GetServerLogs());
  }

  /// Clear server logs
  void clearServerLogs() {
    _serverBloc.add(const ClearServerLogs());
  }

  /// Get server URL for display
  String getServerUrl() {
    if (_isServerRunning && _serverAddress.isNotEmpty) {
      return 'ftp://$_serverAddress:$_serverPort';
    }
    return 'Server not running';
  }

  /// Check if server is ready for connections
  bool get isServerReady => _isServerRunning && _serverAddress.isNotEmpty;
}
