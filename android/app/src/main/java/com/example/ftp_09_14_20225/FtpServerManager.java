package com.example.ftp_09_14_20225;

import android.content.Context;
import android.util.Log;
import java.io.File;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.concurrent.atomic.AtomicInteger;

// Simple FTP Server Implementation
public class FtpServerManager {
    private static final String TAG = "FtpServerManager";
    
    private Context context;
    private AtomicBoolean isServerRunning = new AtomicBoolean(false);
    private AtomicInteger activeConnections = new AtomicInteger(0);
    private List<String> serverLogs = new ArrayList<>();
    private Thread serverThread;
    private SimpleFtpServer ftpServer;
    
    // Server configuration
    private String ipAddress = "0.0.0.0";
    private int port = 2121;
    private String username = "anonymous";
    private String password = "";
    private String rootPath = "/storage/emulated/0";
    private boolean allowAnonymous = true;
    private int maxConnections = 10;

    public FtpServerManager(Context context) {
        this.context = context;
        addLog("FTP Server Manager initialized");
    }

    public Context getContext() {
        return context;
    }

    public boolean startServer(String ipAddress, int port, String username, 
                             String password, String rootPath) {
        // Always stop any existing server first
        if (isServerRunning.get() || ftpServer != null) {
            addLog("Stopping existing server before starting new one");
            stopServer();
            // Wait a bit for cleanup
            try {
                Thread.sleep(50);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
            }
        }

        try {
            this.ipAddress = ipAddress;
            this.port = port;
            this.username = username;
            this.password = password;
            this.rootPath = rootPath;

            // Validate root path
            File rootDir = new File(rootPath);
            if (!rootDir.exists() || !rootDir.isDirectory()) {
                addLog("Invalid root path: " + rootPath);
                return false;
            }

            // Note: Port availability check removed to avoid false positives
            // The server will handle port binding errors gracefully

            try {
                ftpServer = new SimpleFtpServer(ipAddress, port, rootPath, this, username, password);
                ftpServer.start();
                isServerRunning.set(true);
                addLog("FTP Server started successfully on " + ipAddress + ":" + port);
                return true;
            } catch (Exception e) {
                addLog("Failed to start FTP server: " + e.getMessage());
                isServerRunning.set(false);
                ftpServer = null;
                return false;
            }
            
        } catch (Exception e) {
            addLog("Error starting FTP server: " + e.getMessage());
            return false;
        }
    }

    public boolean stopServer() {
        if (!isServerRunning.get() && ftpServer == null) {
            addLog("Server is not running");
            return true; // Return true if already stopped
        }

        try {
            if (ftpServer != null) {
                ftpServer.stop();
                ftpServer = null;
            }
            
            if (serverThread != null && serverThread.isAlive()) {
                serverThread.interrupt();
                serverThread = null;
            }
            
            isServerRunning.set(false);
            activeConnections.set(0);
            addLog("FTP Server stopped");
            return true;
            
        } catch (Exception e) {
            addLog("Error stopping FTP server: " + e.getMessage());
            return false;
        }
    }

    public boolean isServerRunning() {
        return isServerRunning.get();
    }

    public Map<String, Object> getServerStatus() {
        Map<String, Object> status = new HashMap<>();
        status.put("isRunning", isServerRunning.get());
        status.put("ipAddress", ipAddress);
        status.put("port", port);
        status.put("activeConnections", activeConnections.get());
        status.put("maxConnections", maxConnections);
        status.put("rootPath", rootPath);
        return status;
    }

    public int getActiveConnections() {
        // Use the actual clients list size instead of the counter
        // This ensures accurate counting even if there are synchronization issues
        if (ftpServer != null) {
            return SimpleFtpServer.getActiveClientsCount();
        }
        return activeConnections.get();
    }

    public List<String> getServerLogs() {
        synchronized (serverLogs) {
            return new ArrayList<>(serverLogs);
        }
    }

    public boolean configureServer(Integer port, String username, String password, 
                                 String rootPath, Boolean allowAnonymous, Integer maxConnections) {
        try {
            if (port != null) this.port = port;
            if (username != null) this.username = username;
            if (password != null) this.password = password;
            if (rootPath != null) this.rootPath = rootPath;
            if (allowAnonymous != null) this.allowAnonymous = allowAnonymous;
            if (maxConnections != null) this.maxConnections = maxConnections;
            
            addLog("Server configuration updated");
            return true;
        } catch (Exception e) {
            addLog("Error configuring server: " + e.getMessage());
            return false;
        }
    }

    public void addLog(String message) {
        synchronized (serverLogs) {
            String timestamp = java.text.DateFormat.getDateTimeInstance().format(new java.util.Date());
            serverLogs.add("[" + timestamp + "] " + message);
            
            // Keep only last 100 logs
            if (serverLogs.size() > 100) {
                serverLogs.remove(0);
            }
        }
        Log.d(TAG, message);
    }

    public void onClientConnected() {
        // Don't increment counter here - let the actual clients list handle counting
        addLog("Client connected. Active connections: " + getActiveConnections());
    }

    public void onClientDisconnected() {
        // Don't decrement counter here - let the actual clients list handle counting
        addLog("Client disconnected. Active connections: " + getActiveConnections());
    }

    public void setFilteringEnabled(boolean enabled) {
        if (ftpServer != null) {
            ftpServer.setFilteringEnabled(enabled);
            addLog("File filtering " + (enabled ? "enabled" : "disabled"));
        } else {
            addLog("Cannot set filtering - server not running");
        }
    }
    
    public boolean isFilteringEnabled() {
        if (ftpServer != null) {
            return ftpServer.isFilteringEnabled();
        }
        return false; // Default to disabled when server not running
    }

    public void cleanup() {
        if (isServerRunning.get()) {
            stopServer();
        }
    }

    private boolean isPortAvailable(int port) {
        try {
            java.net.ServerSocket serverSocket = new java.net.ServerSocket(port);
            serverSocket.close();
            return true;
        } catch (java.io.IOException e) {
            return false;
        }
    }

    private boolean isPortInUse(int port) {
        try {
            java.net.Socket socket = new java.net.Socket("localhost", port);
            socket.close();
            return true;
        } catch (java.io.IOException e) {
            return false;
        }
    }
}
