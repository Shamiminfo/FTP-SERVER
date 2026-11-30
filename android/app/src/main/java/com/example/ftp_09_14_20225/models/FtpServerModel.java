package com.example.ftp_09_14_20225.models;

import java.util.List;
import java.util.Map;

/**
 * Model class representing FTP Server configuration and status
 * Follows MVVM pattern for data representation
 */
public class FtpServerModel {
    private String ipAddress;
    private int port;
    private String username;
    private String password;
    private String rootPath;
    private boolean allowAnonymous;
    private int maxConnections;
    private boolean isRunning;
    private int activeConnections;
    private List<String> serverLogs;
    private boolean filteringEnabled;

    // Default constructor
    public FtpServerModel() {
        this.ipAddress = "0.0.0.0";
        this.port = 2121;
        this.username = "anonymous";
        this.password = "";
        this.rootPath = "/storage/emulated/0";
        this.allowAnonymous = true;
        this.maxConnections = 10;
        this.isRunning = false;
        this.activeConnections = 0;
        this.filteringEnabled = false;
    }

    // Constructor with parameters
    public FtpServerModel(String ipAddress, int port, String username, String password, 
                         String rootPath, boolean allowAnonymous, int maxConnections) {
        this.ipAddress = ipAddress;
        this.port = port;
        this.username = username;
        this.password = password;
        this.rootPath = rootPath;
        this.allowAnonymous = allowAnonymous;
        this.maxConnections = maxConnections;
        this.isRunning = false;
        this.activeConnections = 0;
        this.filteringEnabled = false;
    }

    // Getters and Setters
    public String getIpAddress() {
        return ipAddress;
    }

    public void setIpAddress(String ipAddress) {
        this.ipAddress = ipAddress;
    }

    public int getPort() {
        return port;
    }

    public void setPort(int port) {
        this.port = port;
    }

    public String getUsername() {
        return username;
    }

    public void setUsername(String username) {
        this.username = username;
    }

    public String getPassword() {
        return password;
    }

    public void setPassword(String password) {
        this.password = password;
    }

    public String getRootPath() {
        return rootPath;
    }

    public void setRootPath(String rootPath) {
        this.rootPath = rootPath;
    }

    public boolean isAllowAnonymous() {
        return allowAnonymous;
    }

    public void setAllowAnonymous(boolean allowAnonymous) {
        this.allowAnonymous = allowAnonymous;
    }

    public int getMaxConnections() {
        return maxConnections;
    }

    public void setMaxConnections(int maxConnections) {
        this.maxConnections = maxConnections;
    }

    public boolean isRunning() {
        return isRunning;
    }

    public void setRunning(boolean running) {
        isRunning = running;
    }

    public int getActiveConnections() {
        return activeConnections;
    }

    public void setActiveConnections(int activeConnections) {
        this.activeConnections = activeConnections;
    }

    public List<String> getServerLogs() {
        return serverLogs;
    }

    public void setServerLogs(List<String> serverLogs) {
        this.serverLogs = serverLogs;
    }

    public boolean isFilteringEnabled() {
        return filteringEnabled;
    }

    public void setFilteringEnabled(boolean filteringEnabled) {
        this.filteringEnabled = filteringEnabled;
    }

    /**
     * Convert model to Map for Flutter communication
     */
    public Map<String, Object> toMap() {
        java.util.Map<String, Object> map = new java.util.HashMap<>();
        map.put("ipAddress", ipAddress);
        map.put("port", port);
        map.put("username", username);
        map.put("password", password);
        map.put("rootPath", rootPath);
        map.put("allowAnonymous", allowAnonymous);
        map.put("maxConnections", maxConnections);
        map.put("isRunning", isRunning);
        map.put("activeConnections", activeConnections);
        map.put("serverLogs", serverLogs);
        map.put("filteringEnabled", filteringEnabled);
        return map;
    }

    /**
     * Create model from Map (from Flutter)
     */
    public static FtpServerModel fromMap(Map<String, Object> map) {
        FtpServerModel model = new FtpServerModel();
        if (map.containsKey("ipAddress")) model.setIpAddress((String) map.get("ipAddress"));
        if (map.containsKey("port")) model.setPort((Integer) map.get("port"));
        if (map.containsKey("username")) model.setUsername((String) map.get("username"));
        if (map.containsKey("password")) model.setPassword((String) map.get("password"));
        if (map.containsKey("rootPath")) model.setRootPath((String) map.get("rootPath"));
        if (map.containsKey("allowAnonymous")) model.setAllowAnonymous((Boolean) map.get("allowAnonymous"));
        if (map.containsKey("maxConnections")) model.setMaxConnections((Integer) map.get("maxConnections"));
        if (map.containsKey("isRunning")) model.setRunning((Boolean) map.get("isRunning"));
        if (map.containsKey("activeConnections")) model.setActiveConnections((Integer) map.get("activeConnections"));
        if (map.containsKey("serverLogs")) model.setServerLogs((List<String>) map.get("serverLogs"));
        if (map.containsKey("filteringEnabled")) model.setFilteringEnabled((Boolean) map.get("filteringEnabled"));
        return model;
    }

    @Override
    public String toString() {
        return "FtpServerModel{" +
                "ipAddress='" + ipAddress + '\'' +
                ", port=" + port +
                ", username='" + username + '\'' +
                ", rootPath='" + rootPath + '\'' +
                ", allowAnonymous=" + allowAnonymous +
                ", maxConnections=" + maxConnections +
                ", isRunning=" + isRunning +
                ", activeConnections=" + activeConnections +
                ", filteringEnabled=" + filteringEnabled +
                '}';
    }
}
