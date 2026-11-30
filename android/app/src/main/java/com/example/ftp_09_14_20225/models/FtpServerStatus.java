package com.example.ftp_09_14_20225.models;

import java.util.Map;
import java.util.HashMap;

/**
 * Model class representing FTP Server status information
 * Follows MVVM pattern for status data representation
 */
public class FtpServerStatus {
    private boolean isRunning;
    private String ipAddress;
    private int port;
    private int activeConnections;
    private int maxConnections;
    private String rootPath;
    private String statusMessage;
    private long uptime;
    private long startTime;

    // Default constructor
    public FtpServerStatus() {
        this.isRunning = false;
        this.ipAddress = "0.0.0.0";
        this.port = 2121;
        this.activeConnections = 0;
        this.maxConnections = 10;
        this.rootPath = "/storage/emulated/0";
        this.statusMessage = "Server stopped";
        this.uptime = 0;
        this.startTime = 0;
    }

    // Constructor with parameters
    public FtpServerStatus(boolean isRunning, String ipAddress, int port, 
                          int activeConnections, int maxConnections, String rootPath) {
        this.isRunning = isRunning;
        this.ipAddress = ipAddress;
        this.port = port;
        this.activeConnections = activeConnections;
        this.maxConnections = maxConnections;
        this.rootPath = rootPath;
        this.statusMessage = isRunning ? "Server running" : "Server stopped";
        this.uptime = 0;
        this.startTime = isRunning ? System.currentTimeMillis() : 0;
    }

    // Getters and Setters
    public boolean isRunning() {
        return isRunning;
    }

    public void setRunning(boolean running) {
        this.isRunning = running;
        if (running && startTime == 0) {
            startTime = System.currentTimeMillis();
        }
        updateUptime();
    }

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

    public int getActiveConnections() {
        return activeConnections;
    }

    public void setActiveConnections(int activeConnections) {
        this.activeConnections = activeConnections;
    }

    public int getMaxConnections() {
        return maxConnections;
    }

    public void setMaxConnections(int maxConnections) {
        this.maxConnections = maxConnections;
    }

    public String getRootPath() {
        return rootPath;
    }

    public void setRootPath(String rootPath) {
        this.rootPath = rootPath;
    }

    public String getStatusMessage() {
        return statusMessage;
    }

    public void setStatusMessage(String statusMessage) {
        this.statusMessage = statusMessage;
    }

    public long getUptime() {
        updateUptime();
        return uptime;
    }

    public void setUptime(long uptime) {
        this.uptime = uptime;
    }

    public long getStartTime() {
        return startTime;
    }

    public void setStartTime(long startTime) {
        this.startTime = startTime;
    }

    /**
     * Update uptime based on current time and start time
     */
    private void updateUptime() {
        if (isRunning && startTime > 0) {
            uptime = System.currentTimeMillis() - startTime;
        }
    }

    /**
     * Get uptime in human readable format
     */
    public String getUptimeString() {
        long uptimeMs = getUptime();
        long seconds = uptimeMs / 1000;
        long minutes = seconds / 60;
        long hours = minutes / 60;
        long days = hours / 24;

        if (days > 0) {
            return String.format("%dd %dh %dm %ds", days, hours % 24, minutes % 60, seconds % 60);
        } else if (hours > 0) {
            return String.format("%dh %dm %ds", hours, minutes % 60, seconds % 60);
        } else if (minutes > 0) {
            return String.format("%dm %ds", minutes, seconds % 60);
        } else {
            return String.format("%ds", seconds);
        }
    }

    /**
     * Convert status to Map for Flutter communication
     */
    public Map<String, Object> toMap() {
        Map<String, Object> map = new HashMap<>();
        map.put("isRunning", isRunning);
        map.put("ipAddress", ipAddress);
        map.put("port", port);
        map.put("activeConnections", activeConnections);
        map.put("maxConnections", maxConnections);
        map.put("rootPath", rootPath);
        map.put("statusMessage", statusMessage);
        map.put("uptime", uptime);
        map.put("uptimeString", getUptimeString());
        map.put("startTime", startTime);
        return map;
    }

    /**
     * Create status from Map (from Flutter)
     */
    public static FtpServerStatus fromMap(Map<String, Object> map) {
        FtpServerStatus status = new FtpServerStatus();
        if (map.containsKey("isRunning")) status.setRunning((Boolean) map.get("isRunning"));
        if (map.containsKey("ipAddress")) status.setIpAddress((String) map.get("ipAddress"));
        if (map.containsKey("port")) status.setPort((Integer) map.get("port"));
        if (map.containsKey("activeConnections")) status.setActiveConnections((Integer) map.get("activeConnections"));
        if (map.containsKey("maxConnections")) status.setMaxConnections((Integer) map.get("maxConnections"));
        if (map.containsKey("rootPath")) status.setRootPath((String) map.get("rootPath"));
        if (map.containsKey("statusMessage")) status.setStatusMessage((String) map.get("statusMessage"));
        if (map.containsKey("uptime")) status.setUptime((Long) map.get("uptime"));
        if (map.containsKey("startTime")) status.setStartTime((Long) map.get("startTime"));
        return status;
    }

    @Override
    public String toString() {
        return "FtpServerStatus{" +
                "isRunning=" + isRunning +
                ", ipAddress='" + ipAddress + '\'' +
                ", port=" + port +
                ", activeConnections=" + activeConnections +
                ", maxConnections=" + maxConnections +
                ", rootPath='" + rootPath + '\'' +
                ", statusMessage='" + statusMessage + '\'' +
                ", uptime=" + getUptimeString() +
                '}';
    }
}
