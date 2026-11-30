package com.example.ftp_09_14_20225.viewmodel;

import android.content.Context;
import android.util.Log;
import com.example.ftp_09_14_20225.models.FtpServerModel;
import com.example.ftp_09_14_20225.models.FtpServerStatus;
import com.example.ftp_09_14_20225.repository.FtpServerRepository;
import java.util.List;
import java.util.Map;
import java.util.Observable;
import java.util.Observer;

/**
 * ViewModel class for FTP Server operations
 * Follows MVVM pattern for business logic and data presentation
 * Acts as a bridge between View (MainActivity) and Model (Repository)
 */
public class FtpServerViewModel extends Observable {
    private static final String TAG = "FtpServerViewModel";
    
    private Context context;
    private FtpServerRepository repository;
    private FtpServerModel currentModel;
    private FtpServerStatus currentStatus;
    private boolean isLoading;

    public FtpServerViewModel(Context context) {
        this.context = context;
        this.repository = new FtpServerRepository(context);
        this.currentModel = new FtpServerModel();
        this.currentStatus = new FtpServerStatus();
        this.isLoading = false;
        Log.d(TAG, "FtpServerViewModel initialized");
    }

    /**
     * Start FTP server with given parameters
     */
    public void startFtpServer(String ipAddress, int port, String username, 
                             String password, String rootPath) {
        setLoading(true);
        
        try {
            Log.d(TAG, "Starting FTP server - IP: " + ipAddress + ", Port: " + port);
            
            // Create model with provided parameters
            FtpServerModel model = new FtpServerModel(ipAddress, port, username, password, rootPath, true, 10);
            
            // Start server through repository
            boolean success = repository.startFtpServer(model);
            
            if (success) {
                currentModel = model;
                updateStatus();
                Log.d(TAG, "FTP server started successfully");
            } else {
                Log.e(TAG, "Failed to start FTP server");
            }
            
            notifyObservers();
            
        } catch (Exception e) {
            Log.e(TAG, "Error starting FTP server: " + e.getMessage());
        } finally {
            setLoading(false);
        }
    }

    /**
     * Stop FTP server
     */
    public void stopFtpServer() {
        setLoading(true);
        
        try {
            Log.d(TAG, "Stopping FTP server");
            
            boolean success = repository.stopFtpServer();
            
            if (success) {
                updateStatus();
                Log.d(TAG, "FTP server stopped successfully");
            } else {
                Log.e(TAG, "Failed to stop FTP server");
            }
            
            notifyObservers();
            
        } catch (Exception e) {
            Log.e(TAG, "Error stopping FTP server: " + e.getMessage());
        } finally {
            setLoading(false);
        }
    }

    /**
     * Check if FTP server is running
     */
    public boolean isFtpServerRunning() {
        try {
            boolean isRunning = repository.isFtpServerRunning();
            currentStatus.setRunning(isRunning);
            return isRunning;
        } catch (Exception e) {
            Log.e(TAG, "Error checking server status: " + e.getMessage());
            return false;
        }
    }

    /**
     * Get FTP server status
     */
    public FtpServerStatus getFtpServerStatus() {
        try {
            currentStatus = repository.getFtpServerStatus();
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
            int connections = repository.getActiveConnections();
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
            List<String> logs = repository.getFtpServerLogs();
            if (logs != null) {
                currentModel.setServerLogs(logs);
            }
            return logs;
        } catch (Exception e) {
            Log.e(TAG, "Error getting server logs: " + e.getMessage());
            return null;
        }
    }

    /**
     * Configure FTP server
     */
    public void configureFtpServer(Integer port, String username, String password, 
                                  String rootPath, Boolean allowAnonymous, Integer maxConnections) {
        setLoading(true);
        
        try {
            Log.d(TAG, "Configuring FTP server");
            
            // Update current model with new configuration
            if (port != null) currentModel.setPort(port);
            if (username != null) currentModel.setUsername(username);
            if (password != null) currentModel.setPassword(password);
            if (rootPath != null) currentModel.setRootPath(rootPath);
            if (allowAnonymous != null) currentModel.setAllowAnonymous(allowAnonymous);
            if (maxConnections != null) currentModel.setMaxConnections(maxConnections);
            
            boolean success = repository.configureFtpServer(currentModel);
            
            if (success) {
                updateStatus();
                Log.d(TAG, "FTP server configured successfully");
            } else {
                Log.e(TAG, "Failed to configure FTP server");
            }
            
            notifyObservers();
            
        } catch (Exception e) {
            Log.e(TAG, "Error configuring FTP server: " + e.getMessage());
        } finally {
            setLoading(false);
        }
    }

    /**
     * Set filtering enabled/disabled
     */
    public void setFilteringEnabled(boolean enabled) {
        try {
            boolean success = repository.setFilteringEnabled(enabled);
            if (success) {
                currentModel.setFilteringEnabled(enabled);
                Log.d(TAG, "Filtering " + (enabled ? "enabled" : "disabled"));
            } else {
                Log.e(TAG, "Failed to set filtering");
            }
            notifyObservers();
        } catch (Exception e) {
            Log.e(TAG, "Error setting filtering: " + e.getMessage());
        }
    }

    /**
     * Check if filtering is enabled
     */
    public boolean isFilteringEnabled() {
        try {
            boolean enabled = repository.isFilteringEnabled();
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
     * Get current FTP server status
     */
    public FtpServerStatus getCurrentStatus() {
        return currentStatus;
    }

    /**
     * Check if ViewModel is loading
     */
    public boolean isLoading() {
        return isLoading;
    }

    /**
     * Set loading state
     */
    private void setLoading(boolean loading) {
        this.isLoading = loading;
        notifyObservers();
    }

    /**
     * Update status from repository
     */
    private void updateStatus() {
        try {
            currentStatus = repository.getFtpServerStatus();
            currentModel = repository.getCurrentModel();
        } catch (Exception e) {
            Log.e(TAG, "Error updating status: " + e.getMessage());
        }
    }

    /**
     * Refresh all data from repository
     */
    public void refreshData() {
        try {
            Log.d(TAG, "Refreshing data from repository");
            updateStatus();
            notifyObservers();
        } catch (Exception e) {
            Log.e(TAG, "Error refreshing data: " + e.getMessage());
        }
    }

    /**
     * Cleanup resources
     */
    public void cleanup() {
        try {
            if (repository != null) {
                repository.cleanup();
            }
            Log.d(TAG, "FtpServerViewModel cleanup completed");
        } catch (Exception e) {
            Log.e(TAG, "Error during cleanup: " + e.getMessage());
        }
    }

    /**
     * Get repository instance (for direct access if needed)
     */
    public FtpServerRepository getRepository() {
        return repository;
    }

    /**
     * Add observer for data changes
     */
    public void addObserver(Observer observer) {
        super.addObserver(observer);
    }

    /**
     * Remove observer
     */
    public void removeObserver(Observer observer) {
        super.deleteObserver(observer);
    }

    /**
     * Notify observers of data changes
     */
    @Override
    public void notifyObservers() {
        setChanged();
        super.notifyObservers();
    }
}
