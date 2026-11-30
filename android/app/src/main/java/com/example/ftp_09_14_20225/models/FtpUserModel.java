package com.example.ftp_09_14_20225.models;

import java.util.List;
import java.util.ArrayList;
import java.util.Map;
import java.util.HashMap;

/**
 * Enhanced FtpUser model following MVVM pattern
 * This is a refactored version of the original FtpUser class
 */
public class FtpUserModel {
    private String id;
    private String username;
    private String email;
    private String role;
    private List<String> permissions;
    private String rootPath;
    private int maxConnections;
    private int maxFileSize;
    private boolean isActive;
    private long createdAt;
    private long lastLogin;
    private String passwordHash;

    // Default constructor
    public FtpUserModel() {
        this.permissions = new ArrayList<>();
        this.isActive = true;
        this.maxConnections = 5;
        this.maxFileSize = 100; // 100 MB default
        this.createdAt = System.currentTimeMillis();
        this.lastLogin = 0;
    }

    // Constructor with parameters
    public FtpUserModel(String id, String username, String email, String role, 
                       List<String> permissions, String rootPath, int maxConnections, 
                       int maxFileSize, boolean isActive) {
        this.id = id;
        this.username = username;
        this.email = email;
        this.role = role;
        this.permissions = permissions != null ? permissions : new ArrayList<>();
        this.rootPath = rootPath;
        this.maxConnections = maxConnections;
        this.maxFileSize = maxFileSize;
        this.isActive = isActive;
        this.createdAt = System.currentTimeMillis();
        this.lastLogin = 0;
    }

    // Getters and Setters
    public String getId() { 
        return id; 
    }
    
    public void setId(String id) { 
        this.id = id; 
    }

    public String getUsername() { 
        return username; 
    }
    
    public void setUsername(String username) { 
        this.username = username; 
    }

    public String getEmail() { 
        return email; 
    }
    
    public void setEmail(String email) { 
        this.email = email; 
    }

    public String getRole() { 
        return role; 
    }
    
    public void setRole(String role) { 
        this.role = role; 
    }

    public List<String> getPermissions() { 
        return permissions; 
    }
    
    public void setPermissions(List<String> permissions) { 
        this.permissions = permissions != null ? permissions : new ArrayList<>(); 
    }

    public String getRootPath() { 
        return rootPath; 
    }
    
    public void setRootPath(String rootPath) { 
        this.rootPath = rootPath; 
    }

    public int getMaxConnections() { 
        return maxConnections; 
    }
    
    public void setMaxConnections(int maxConnections) { 
        this.maxConnections = maxConnections; 
    }

    public int getMaxFileSize() { 
        return maxFileSize; 
    }
    
    public void setMaxFileSize(int maxFileSize) { 
        this.maxFileSize = maxFileSize; 
    }

    public boolean isActive() { 
        return isActive; 
    }
    
    public void setActive(boolean active) { 
        isActive = active; 
    }

    public long getCreatedAt() {
        return createdAt;
    }

    public void setCreatedAt(long createdAt) {
        this.createdAt = createdAt;
    }

    public long getLastLogin() {
        return lastLogin;
    }

    public void setLastLogin(long lastLogin) {
        this.lastLogin = lastLogin;
    }

    public String getPasswordHash() {
        return passwordHash;
    }

    public void setPasswordHash(String passwordHash) {
        this.passwordHash = passwordHash;
    }

    // Permission checking methods
    public boolean hasPermission(String permission) {
        return permissions.contains(permission) || "admin".equals(role);
    }

    public boolean canAccessPath(String path) {
        if ("admin".equals(role)) return true;
        if (rootPath == null) return true;
        return path.startsWith(rootPath);
    }

    public boolean canReadFiles() {
        return hasPermission("readFiles");
    }

    public boolean canWriteFiles() {
        return hasPermission("writeFiles");
    }

    public boolean canDeleteFiles() {
        return hasPermission("deleteFiles");
    }

    public boolean canCreateDirectories() {
        return hasPermission("createDirectories");
    }

    public boolean canDeleteDirectories() {
        return hasPermission("deleteDirectories");
    }

    public boolean canUploadLargeFiles() {
        return hasPermission("uploadLargeFiles");
    }

    public boolean canDownloadLargeFiles() {
        return hasPermission("downloadLargeFiles");
    }

    /**
     * Add a permission to the user
     */
    public void addPermission(String permission) {
        if (!permissions.contains(permission)) {
            permissions.add(permission);
        }
    }

    /**
     * Remove a permission from the user
     */
    public void removePermission(String permission) {
        permissions.remove(permission);
    }

    /**
     * Check if user has any of the given permissions
     */
    public boolean hasAnyPermission(List<String> requiredPermissions) {
        for (String permission : requiredPermissions) {
            if (hasPermission(permission)) {
                return true;
            }
        }
        return false;
    }

    /**
     * Check if user has all of the given permissions
     */
    public boolean hasAllPermissions(List<String> requiredPermissions) {
        for (String permission : requiredPermissions) {
            if (!hasPermission(permission)) {
                return false;
            }
        }
        return true;
    }

    /**
     * Convert model to Map for Flutter communication
     */
    public Map<String, Object> toMap() {
        Map<String, Object> map = new HashMap<>();
        map.put("id", id);
        map.put("username", username);
        map.put("email", email);
        map.put("role", role);
        map.put("permissions", permissions);
        map.put("rootPath", rootPath);
        map.put("maxConnections", maxConnections);
        map.put("maxFileSize", maxFileSize);
        map.put("isActive", isActive);
        map.put("createdAt", createdAt);
        map.put("lastLogin", lastLogin);
        return map;
    }

    /**
     * Create model from Map (from Flutter)
     */
    public static FtpUserModel fromMap(Map<String, Object> map) {
        FtpUserModel user = new FtpUserModel();
        if (map.containsKey("id")) user.setId((String) map.get("id"));
        if (map.containsKey("username")) user.setUsername((String) map.get("username"));
        if (map.containsKey("email")) user.setEmail((String) map.get("email"));
        if (map.containsKey("role")) user.setRole((String) map.get("role"));
        if (map.containsKey("permissions")) user.setPermissions((List<String>) map.get("permissions"));
        if (map.containsKey("rootPath")) user.setRootPath((String) map.get("rootPath"));
        if (map.containsKey("maxConnections")) user.setMaxConnections((Integer) map.get("maxConnections"));
        if (map.containsKey("maxFileSize")) user.setMaxFileSize((Integer) map.get("maxFileSize"));
        if (map.containsKey("isActive")) user.setActive((Boolean) map.get("isActive"));
        if (map.containsKey("createdAt")) user.setCreatedAt((Long) map.get("createdAt"));
        if (map.containsKey("lastLogin")) user.setLastLogin((Long) map.get("lastLogin"));
        return user;
    }

    /**
     * Update last login time
     */
    public void updateLastLogin() {
        this.lastLogin = System.currentTimeMillis();
    }

    /**
     * Check if user account is locked or expired
     */
    public boolean isAccountValid() {
        return isActive && (lastLogin == 0 || (System.currentTimeMillis() - lastLogin) < (365L * 24 * 60 * 60 * 1000)); // 1 year
    }

    @Override
    public String toString() {
        return "FtpUserModel{" +
                "id='" + id + '\'' +
                ", username='" + username + '\'' +
                ", email='" + email + '\'' +
                ", role='" + role + '\'' +
                ", permissions=" + permissions +
                ", rootPath='" + rootPath + '\'' +
                ", maxConnections=" + maxConnections +
                ", maxFileSize=" + maxFileSize +
                ", isActive=" + isActive +
                ", createdAt=" + createdAt +
                ", lastLogin=" + lastLogin +
                '}';
    }

    @Override
    public boolean equals(Object obj) {
        if (this == obj) return true;
        if (obj == null || getClass() != obj.getClass()) return false;
        FtpUserModel that = (FtpUserModel) obj;
        return id != null ? id.equals(that.id) : that.id == null;
    }

    @Override
    public int hashCode() {
        return id != null ? id.hashCode() : 0;
    }
}
