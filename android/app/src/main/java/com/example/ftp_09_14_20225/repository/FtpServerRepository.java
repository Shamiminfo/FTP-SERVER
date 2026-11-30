package com.example.ftp_09_14_20225.repository;

import android.content.Context;
import android.util.Log;
import com.example.ftp_09_14_20225.models.FtpServerModel;
import com.example.ftp_09_14_20225.models.FtpServerStatus;
import com.example.ftp_09_14_20225.FtpServerManager;
import java.util.List;
import java.util.Map;

/**
 * Repository class for FTP Server data management
 * Follows MVVM pattern for data access layer
 * Handles all FTP server operations and data persistence
 */
public class FtpServerRepository {
    private static final String TAG = "FtpServerRepository";
    
    private Context context;
    private FtpServerManager ftpServerManager;
    private FtpServerModel currentModel;
    private FtpServerStatus currentStatus;

    public FtpServerRepository(Context context) {
        this.context = context;
        this.ftpServerManager = new FtpServerManager(context);
        this.currentModel = new FtpServerModel();
        this.currentStatus = new FtpServerStatus();
        Log.d(TAG, "FtpServerRepository initialized");
    }

    /**
     * Start FTP server with given configuration
     */
    public boolean startFtpServer(FtpServerModel model) {
        try {
            Log.d(TAG, "Starting FTP server with model: " + model.toString());
            
            boolean success = ftpServerManager.startServer(
                model.getIpAddress(),
                model.getPort(),
                model.getUsername(),
                model.getPassword(),
                model.getRootPath()
            );
            
            if (success) {
                this.currentModel = model;
                updateStatusFromManager();
                Log.d(TAG, "FTP server started successfully");
            } else {
                Log.e(TAG, "Failed to start FTP server");
            }
            
            return success;
        } catch (Exception e) {
            Log.e(TAG, "Error starting FTP server: " + e.getMessage());
            return false;
        }
    }

    /**
     * Stop FTP server
     */
    public boolean stopFtpServer() {
        try {
            Log.d(TAG, "Stopping FTP server");
            
            boolean success = ftpServerManager.stopServer();
            
            if (success) {
                currentStatus.setRunning(false);
                currentStatus.setStatusMessage("Server stopped");
                currentStatus.setActiveConnections(0);
                Log.d(TAG, "FTP server stopped successfully");
            } else {
                Log.e(TAG, "Failed to stop FTP server");
            }
            
            return success;
        } catch (Exception e) {
            Log.e(TAG, "Error stopping FTP server: " + e.getMessage());
            return false;
        }
    }

    /**
     * Check if FTP server is running
     */
    public boolean isFtpServerRunning() {
        try {
            boolean isRunning = ftpServerManager.isServerRunning();
            currentStatus.setRunning(isRunning);
            return isRunning;
        } catch (Exception e) {
            Log.e(TAG, "Error checking server status: " + e.getMessage());
            return false;
        }
    }

    /**
     * Get current FTP server status
     */
    public FtpServerStatus getFtpServerStatus() {
        try {
            updateStatusFromManager();
            return currentStatus;
        } catch (Exception e) {
            Log.e(TAG, "Error getting server status: " + e.getMessage());
            return currentStatus;
        }
    }

    /**
     * Get active connections count
     */
    public int getActiveConnections() {
        try {
            int connections = ftpServerManager.getActiveConnections();
            currentStatus.setActiveConnections(connections);
            return connections;
        } catch (Exception e) {
            Log.e(TAG, "Error getting active connections: " + e.getMessage());
            return 0;
        }
    }

    /**
     * Get server logs
     */
    public List<String> getFtpServerLogs() {
        try {
            List<String> logs = ftpServerManager.getServerLogs();
            currentModel.setServerLogs(logs);
            return logs;
        } catch (Exception e) {
            Log.e(TAG, "Error getting server logs: " + e.getMessage());
            return null;
        }
    }

    /**
     * Configure FTP server
     */
    public boolean configureFtpServer(FtpServerModel model) {
        try {
            Log.d(TAG, "Configuring FTP server with model: " + model.toString());
            
            boolean success = ftpServerManager.configureServer(
                model.getPort(),
                model.getUsername(),
                model.getPassword(),
                model.getRootPath(),
                model.isAllowAnonymous(),
                model.getMaxConnections()
            );
            
            if (success) {
                this.currentModel = model;
                Log.d(TAG, "FTP server configured successfully");
            } else {
                Log.e(TAG, "Failed to configure FTP server");
            }
            
            return success;
        } catch (Exception e) {
            Log.e(TAG, "Error configuring FTP server: " + e.getMessage());
            return false;
        }
    }

    /**
     * Set filtering enabled/disabled
     */
    public boolean setFilteringEnabled(boolean enabled) {
        try {
            ftpServerManager.setFilteringEnabled(enabled);
            currentModel.setFilteringEnabled(enabled);
            Log.d(TAG, "Filtering " + (enabled ? "enabled" : "disabled"));
            return true;
        } catch (Exception e) {
            Log.e(TAG, "Error setting filtering: " + e.getMessage());
            return false;
        }
    }

    /**
     * Check if filtering is enabled
     */
    public boolean isFilteringEnabled() {
        try {
            boolean enabled = ftpServerManager.isFilteringEnabled();
            currentModel.setFilteringEnabled(enabled);
            return enabled;
        } catch (Exception e) {
            Log.e(TAG, "Error checking filtering status: " + e.getMessage());
            return false;
        }
    }

    /**
     * Get current FTP server model
     */
    public FtpServerModel getCurrentModel() {
        return currentModel;
    }

    /**
     * Update current model
     */
    public void updateCurrentModel(FtpServerModel model) {
        this.currentModel = model;
    }

    /**
     * Update status from FTP server manager
     */
    private void updateStatusFromManager() {
        try {
            Map<String, Object> statusMap = ftpServerManager.getServerStatus();
            
            currentStatus.setRunning((Boolean) statusMap.get("isRunning"));
            currentStatus.setIpAddress((String) statusMap.get("ipAddress"));
            currentStatus.setPort((Integer) statusMap.get("port"));
            currentStatus.setActiveConnections((Integer) statusMap.get("activeConnections"));
            currentStatus.setMaxConnections((Integer) statusMap.get("maxConnections"));
            currentStatus.setRootPath((String) statusMap.get("rootPath"));
            
            if (currentStatus.isRunning()) {
                currentStatus.setStatusMessage("Server running on " + 
                    currentStatus.getIpAddress() + ":" + currentStatus.getPort());
            } else {
                currentStatus.setStatusMessage("Server stopped");
            }
            
        } catch (Exception e) {
            Log.e(TAG, "Error updating status from manager: " + e.getMessage());
        }
    }

    /**
     * Cleanup resources
     */
    public void cleanup() {
        try {
            if (ftpServerManager != null) {
                ftpServerManager.cleanup();
            }
            Log.d(TAG, "FtpServerRepository cleanup completed");
        } catch (Exception e) {
            Log.e(TAG, "Error during cleanup: " + e.getMessage());
        }
    }

    /**
     * Get FTP server manager instance (for direct access if needed)
     */
    public FtpServerManager getFtpServerManager() {
        return ftpServerManager;
    }
}
