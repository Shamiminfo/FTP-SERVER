package com.example.ftp_09_14_20225;

import android.os.Bundle;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.MethodCall;
import java.util.Map;
import java.util.HashMap;
import java.util.Observer;
import java.util.Observable;
import com.example.ftp_09_14_20225.viewmodel.FtpServerViewModel;
import com.example.ftp_09_14_20225.models.FtpServerModel;
import com.example.ftp_09_14_20225.models.FtpServerStatus;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import android.os.Handler;
import android.os.Looper;

public class MainActivity extends FlutterActivity implements Observer {
    private static final String CHANNEL = "ftp_server_channel";
    private static final String AUTH_CHANNEL = "ftp_auth_channel";
    private static MainActivity instance;
    private FtpServerViewModel ftpServerViewModel;
    private MethodChannel authChannel;
    private final ExecutorService executorService = Executors.newSingleThreadExecutor();
    private final Handler mainHandler = new Handler(Looper.getMainLooper());

    public static void stopServerFromService() {
        if (instance != null && instance.ftpServerViewModel != null) {
            instance.executorService.execute(() -> {
                instance.ftpServerViewModel.stopFtpServer();
            });
        }
    }

    @Override
    public void configureFlutterEngine(FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        instance = this;
        
        // Initialize ViewModel with MVVM pattern
        ftpServerViewModel = new FtpServerViewModel(this);
        ftpServerViewModel.addObserver(this);
        
        // Setup FTP Server Channel
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), CHANNEL)
            .setMethodCallHandler(
                (call, result) -> {
                    switch (call.method) {
                        case "startFtpServer":
                            startFtpServer(call, result);
                            break;
                        case "stopFtpServer":
                            stopFtpServer(result);
                            break;
                        case "isFtpServerRunning":
                            isFtpServerRunning(result);
                            break;
                        case "getFtpServerStatus":
                            getFtpServerStatus(result);
                            break;
                        case "getActiveConnections":
                            getActiveConnections(result);
                            break;
                        case "getFtpServerLogs":
                            getFtpServerLogs(result);
                            break;
                        case "configureFtpServer":
                            configureFtpServer(call, result);
                            break;
                        case "setFilteringEnabled":
                            setFilteringEnabled(call, result);
                            break;
                        case "isFilteringEnabled":
                            isFilteringEnabled(result);
                            break;
                        case "scanMediaFile":
                            String mediaPath = call.argument("path");
                            if (mediaPath != null) {
                                android.media.MediaScannerConnection.scanFile(this, new String[]{mediaPath}, null, null);
                            }
                            result.success(true);
                            break;
                        default:
                            result.notImplemented();
                            break;
                    }
                }
            );

        // Setup Authentication Channel
        authChannel = new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), AUTH_CHANNEL);
        authChannel.setMethodCallHandler(
            (call, result) -> {
                switch (call.method) {
                    case "authenticateUser":
                        authenticateUser(call, result);
                        break;
                    case "getUserPermissions":
                        getUserPermissions(call, result);
                        break;
                    case "checkPathAccess":
                        checkPathAccess(call, result);
                        break;
                    case "getUserRootPath":
                        getUserRootPath(call, result);
                        break;
                    case "getUserLimits":
                        getUserLimits(call, result);
                        break;
                    case "forceDisconnectUser":
                        forceDisconnectUser(call, result);
                        break;
                    case "forceDisconnectByIP":
                        forceDisconnectByIP(call, result);
                        break;
                    case "getConnectedUsers":
                        getConnectedUsers(result);
                        break;
                    case "updateLiveUserConfig":
                        updateLiveUserConfig(call, result);
                        break;
                    default:
                        result.notImplemented();
                        break;
                }
            }
        );

        // Set auth channel for FTP server
        SimpleFtpServer.setAuthChannel(authChannel);
        
        // Set auth channel in ViewModel's repository
        ftpServerViewModel.getRepository().getFtpServerManager();
    }

    private void startFtpServer(MethodCall call, MethodChannel.Result result) {
        executorService.execute(() -> {
            try {
                String ipAddress = call.argument("ipAddress");
                int port = call.argument("port");
                String username = call.argument("username");
                String password = call.argument("password");
                String rootPath = call.argument("rootPath");

                // Use ViewModel to start server
                ftpServerViewModel.startFtpServer(ipAddress, port, username, password, rootPath);
                
                // Get result from ViewModel
                boolean success = ftpServerViewModel.isFtpServerRunning();
                if (success) {
                    try {
                        android.content.Intent serviceIntent = new android.content.Intent(MainActivity.this, com.example.ftp_09_14_20225.services.FtpForegroundService.class);
                        serviceIntent.setAction(com.example.ftp_09_14_20225.services.FtpForegroundService.ACTION_START);
                        serviceIntent.putExtra(com.example.ftp_09_14_20225.services.FtpForegroundService.EXTRA_SERVER_INFO, ipAddress + ":" + port);
                        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                            startForegroundService(serviceIntent);
                        } else {
                            startService(serviceIntent);
                        }
                    } catch (Exception err) {
                        android.util.Log.e("MainActivity", "Failed to start foreground service: " + err.getMessage());
                    }
                }
                mainHandler.post(() -> result.success(success));
            } catch (Exception e) {
                mainHandler.post(() -> result.error("FTP_ERROR", "Failed to start FTP server: " + e.getMessage(), null));
            }
        });
    }

    private void stopFtpServer(MethodChannel.Result result) {
        executorService.execute(() -> {
            try {
                // Use ViewModel to stop server
                ftpServerViewModel.stopFtpServer();
                
                try {
                    android.content.Intent serviceIntent = new android.content.Intent(MainActivity.this, com.example.ftp_09_14_20225.services.FtpForegroundService.class);
                    stopService(serviceIntent);
                } catch (Exception ignored) {}

                // Get result from ViewModel
                boolean success = !ftpServerViewModel.isFtpServerRunning();
                mainHandler.post(() -> result.success(success));
            } catch (Exception e) {
                mainHandler.post(() -> result.error("FTP_ERROR", "Failed to stop FTP server: " + e.getMessage(), null));
            }
        });
    }

    private void isFtpServerRunning(MethodChannel.Result result) {
        try {
            // Use ViewModel to check server status
            boolean isRunning = ftpServerViewModel.isFtpServerRunning();
            result.success(isRunning);
        } catch (Exception e) {
            result.error("FTP_ERROR", "Failed to check server status: " + e.getMessage(), null);
        }
    }

    private void getFtpServerStatus(MethodChannel.Result result) {
        try {
            // Use ViewModel to get server status
            FtpServerStatus status = ftpServerViewModel.getFtpServerStatus();
            result.success(status.toMap());
        } catch (Exception e) {
            result.error("FTP_ERROR", "Failed to get server status: " + e.getMessage(), null);
        }
    }

    private void getActiveConnections(MethodChannel.Result result) {
        try {
            // Use ViewModel to get active connections
            int connections = ftpServerViewModel.getActiveConnections();
            result.success(connections);
        } catch (Exception e) {
            result.error("FTP_ERROR", "Failed to get active connections: " + e.getMessage(), null);
        }
    }

    private void getFtpServerLogs(MethodChannel.Result result) {
        try {
            // Use ViewModel to get server logs
            java.util.List<String> logs = ftpServerViewModel.getFtpServerLogs();
            result.success(logs);
        } catch (Exception e) {
            result.error("FTP_ERROR", "Failed to get server logs: " + e.getMessage(), null);
        }
    }

    private void configureFtpServer(MethodCall call, MethodChannel.Result result) {
        executorService.execute(() -> {
            try {
                Integer port = call.argument("port");
                String username = call.argument("username");
                String password = call.argument("password");
                String rootPath = call.argument("rootPath");
                Boolean allowAnonymous = call.argument("allowAnonymous");
                Integer maxConnections = call.argument("maxConnections");

                // Use ViewModel to configure server
                ftpServerViewModel.configureFtpServer(port, username, password, rootPath, allowAnonymous, maxConnections);
                
                // Return success (ViewModel handles the actual configuration)
                mainHandler.post(() -> result.success(true));
            } catch (Exception e) {
                mainHandler.post(() -> result.error("FTP_ERROR", "Failed to configure FTP server: " + e.getMessage(), null));
            }
        });
    }

    private void setFilteringEnabled(MethodCall call, MethodChannel.Result result) {
        try {
            boolean enabled = call.argument("enabled");
            // Use ViewModel to set filtering
            ftpServerViewModel.setFilteringEnabled(enabled);
            result.success(true);
        } catch (Exception e) {
            result.error("FTP_ERROR", "Failed to set filtering: " + e.getMessage(), null);
        }
    }

    private void isFilteringEnabled(MethodChannel.Result result) {
        try {
            // Use ViewModel to check filtering status
            boolean enabled = ftpServerViewModel.isFilteringEnabled();
            result.success(enabled);
        } catch (Exception e) {
            result.error("FTP_ERROR", "Failed to get filtering status: " + e.getMessage(), null);
        }
    }

    // Authentication Methods
    private void authenticateUser(MethodCall call, MethodChannel.Result result) {
        try {
            String username = call.argument("username");
            String password = call.argument("password");
            
            Map<String, Object> args = new HashMap<>();
            args.put("username", username);
            args.put("password", password);
            
            authChannel.invokeMethod("authenticateUser", args, new MethodChannel.Result() {
                @Override
                public void success(Object response) {
                    result.success(response);
                }
                
                @Override
                public void error(String errorCode, String errorMessage, Object errorDetails) {
                    result.error(errorCode, errorMessage, errorDetails);
                }
                
                @Override
                public void notImplemented() {
                    result.notImplemented();
                }
            });
        } catch (Exception e) {
            result.error("AUTH_ERROR", "Authentication failed: " + e.getMessage(), null);
        }
    }

    private void getUserPermissions(MethodCall call, MethodChannel.Result result) {
        try {
            String username = call.argument("username");
            
            Map<String, Object> args = new HashMap<>();
            args.put("username", username);
            
            authChannel.invokeMethod("getUserPermissions", args, new MethodChannel.Result() {
                @Override
                public void success(Object response) {
                    result.success(response);
                }
                
                @Override
                public void error(String errorCode, String errorMessage, Object errorDetails) {
                    result.error(errorCode, errorMessage, errorDetails);
                }
                
                @Override
                public void notImplemented() {
                    result.notImplemented();
                }
            });
        } catch (Exception e) {
            result.error("AUTH_ERROR", "Failed to get permissions: " + e.getMessage(), null);
        }
    }

    private void checkPathAccess(MethodCall call, MethodChannel.Result result) {
        try {
            String username = call.argument("username");
            String path = call.argument("path");
            
            Map<String, Object> args = new HashMap<>();
            args.put("username", username);
            args.put("path", path);
            
            authChannel.invokeMethod("checkPathAccess", args, new MethodChannel.Result() {
                @Override
                public void success(Object response) {
                    result.success(response);
                }
                
                @Override
                public void error(String errorCode, String errorMessage, Object errorDetails) {
                    result.error(errorCode, errorMessage, errorDetails);
                }
                
                @Override
                public void notImplemented() {
                    result.notImplemented();
                }
            });
        } catch (Exception e) {
            result.error("AUTH_ERROR", "Failed to check path access: " + e.getMessage(), null);
        }
    }

    private void getUserRootPath(MethodCall call, MethodChannel.Result result) {
        try {
            String username = call.argument("username");
            
            Map<String, Object> args = new HashMap<>();
            args.put("username", username);
            
            authChannel.invokeMethod("getUserRootPath", args, new MethodChannel.Result() {
                @Override
                public void success(Object response) {
                    result.success(response);
                }
                
                @Override
                public void error(String errorCode, String errorMessage, Object errorDetails) {
                    result.error(errorCode, errorMessage, errorDetails);
                }
                
                @Override
                public void notImplemented() {
                    result.notImplemented();
                }
            });
        } catch (Exception e) {
            result.error("AUTH_ERROR", "Failed to get root path: " + e.getMessage(), null);
        }
    }

    private void getUserLimits(MethodCall call, MethodChannel.Result result) {
        try {
            String username = call.argument("username");
            
            Map<String, Object> args = new HashMap<>();
            args.put("username", username);
            
            authChannel.invokeMethod("getUserLimits", args, new MethodChannel.Result() {
                @Override
                public void success(Object response) {
                    result.success(response);
                }
                
                @Override
                public void error(String errorCode, String errorMessage, Object errorDetails) {
                    result.error(errorCode, errorMessage, errorDetails);
                }
                
                @Override
                public void notImplemented() {
                    result.notImplemented();
                }
            });
        } catch (Exception e) {
            result.error("AUTH_ERROR", "Failed to get user limits: " + e.getMessage(), null);
        }
    }

    // Security Methods - Force Disconnect Functionality
    private void forceDisconnectUser(MethodCall call, MethodChannel.Result result) {
        try {
            String username = call.argument("username");
            
            if (username == null || username.isEmpty()) {
                result.error("INVALID_PARAMS", "Username is required", null);
                return;
            }
            
            // Import the authentication service
            com.example.ftp_09_14_20225.managers.FtpUserAuthenticationService.forceDisconnectUser(username);
            
            result.success(true);
        } catch (Exception e) {
            result.error("SECURITY_ERROR", "Failed to force disconnect user: " + e.getMessage(), null);
        }
    }

    private void forceDisconnectByIP(MethodCall call, MethodChannel.Result result) {
        try {
            String ipAddress = call.argument("ipAddress");
            
            if (ipAddress == null || ipAddress.isEmpty()) {
                result.error("INVALID_PARAMS", "IP address is required", null);
                return;
            }
            
            // Import the authentication service
            com.example.ftp_09_14_20225.managers.FtpUserAuthenticationService.forceDisconnectByIP(ipAddress);
            
            result.success(true);
        } catch (Exception e) {
            result.error("SECURITY_ERROR", "Failed to force disconnect IP: " + e.getMessage(), null);
        }
    }

    private void getConnectedUsers(MethodChannel.Result result) {
        try {
            // Import the authentication service
            java.util.List<java.util.Map<String, Object>> connectedUsers = 
                com.example.ftp_09_14_20225.managers.FtpUserAuthenticationService.getConnectedUsers();
            
            result.success(connectedUsers);
        } catch (Exception e) {
            result.error("SECURITY_ERROR", "Failed to get connected users: " + e.getMessage(), null);
        }
    }

    private void updateLiveUserConfig(MethodCall call, MethodChannel.Result result) {
        try {
            String username = call.argument("username");
            java.util.List<String> permissions = call.argument("permissions");
            String rootPath = call.argument("rootPath");
            Integer maxConnections = call.argument("maxConnections");
            Integer maxFileSize = call.argument("maxFileSize");
            
            if (username != null && permissions != null && rootPath != null && maxConnections != null && maxFileSize != null) {
                com.example.ftp_09_14_20225.SimpleFtpServer.updateLiveUserConfig(username, permissions, rootPath, maxConnections, maxFileSize);
                result.success(true);
            } else {
                result.error("INVALID_ARGS", "Missing required arguments", null);
            }
        } catch (Exception e) {
            result.error("FTP_ERROR", "Failed to update live user config: " + e.getMessage(), null);
        }
    }

    @Override
    protected void onDestroy() {
        super.onDestroy();
        // Cleanup ViewModel resources
        if (ftpServerViewModel != null) {
            ftpServerViewModel.removeObserver(this);
            ftpServerViewModel.cleanup();
        }
    }

    /**
     * Observer implementation for ViewModel updates
     * This method is called when the ViewModel notifies observers of data changes
     */
    @Override
    public void update(Observable observable, Object data) {
        // Handle ViewModel updates if needed
        // This can be used to update UI or perform other actions when data changes
        if (observable instanceof FtpServerViewModel) {
            FtpServerViewModel viewModel = (FtpServerViewModel) observable;
            // You can access current model and status here if needed
            FtpServerModel model = viewModel.getCurrentModel();
            FtpServerStatus status = viewModel.getCurrentStatus();
            
            // Log the update for debugging
            android.util.Log.d("MainActivity", "ViewModel updated - Server running: " + status.isRunning());
        }
    }
}
