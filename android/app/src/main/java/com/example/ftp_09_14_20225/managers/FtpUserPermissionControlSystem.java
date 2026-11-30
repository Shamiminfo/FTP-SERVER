package com.example.ftp_09_14_20225.managers;

import java.io.File;
import java.util.List;
import com.example.ftp_09_14_20225.handlers.FtpClientConnectionHandler;
import com.example.ftp_09_14_20225.models.FtpUserModel;

/**
 * FTP User Permission Control System
 * Manages user permissions, access control, and security validation for FTP operations
 * Separated for better maintainability, security, and modular design
 */
public class FtpUserPermissionControlSystem {
    private static final String TAG = "FtpUserPermissionControlSystem";
    
    private FtpClientConnectionHandler clientHandler;

    public FtpUserPermissionControlSystem(FtpClientConnectionHandler clientHandler) {
        this.clientHandler = clientHandler;
    }

    public boolean checkPermission(String permission) {
        if (clientHandler.getCurrentUser() == null) {
            clientHandler.getManager().addLog("Permission check failed - no user logged in");
            return false;
        }
        
        List<String> userPermissions = clientHandler.getCurrentUser().getPermissions();
        if (userPermissions == null) {
            clientHandler.getManager().addLog("Permission check failed - no permissions found for user: " + clientHandler.getCurrentUsername());
            return false;
        }
        
        boolean hasPermission = userPermissions.contains(permission);
        if (!hasPermission) {
            clientHandler.getManager().addLog("Permission denied - user " + clientHandler.getCurrentUsername() + " does not have permission: " + permission);
        }
        
        return hasPermission;
    }
    
    public boolean checkReadPermission() {
        return checkPermission("View Directory");
    }
    
    public boolean checkDownloadPermission() {
        return checkPermission("Download");
    }
    
    public boolean checkWritePermission() {
        return checkPermission("Upload");
    }
    
    public boolean checkDeletePermission() {
        return checkPermission("Delete");
    }
    
    public boolean checkCreateDirectoryPermission() {
        return checkPermission("Create Folder");
    }
    
    public boolean checkDeleteDirectoryPermission() {
        return checkPermission("Delete");
    }
    
    public boolean checkRenamePermission() {
        return checkPermission("Rename");
    }
    
    public boolean checkUploadLargeFilePermission() {
        return checkPermission("Upload");
    }
    
    public boolean checkDownloadLargeFilePermission() {
        return checkPermission("Download");
    }
    
    public boolean checkFileSizeLimit(File file) {
        if (clientHandler.getCurrentUser() == null || file == null || !file.isFile()) {
            return true; // No limit if no user or not a file
        }
        
        long fileSize = file.length();
        long maxSizeBytes = clientHandler.getCurrentUser().getMaxFileSize() * 1024 * 1024; // Convert MB to bytes
        
        if (fileSize > maxSizeBytes) {
            // Check if user has permission for large files
            boolean canUploadLarge = checkUploadLargeFilePermission();
            boolean canDownloadLarge = checkDownloadLargeFilePermission();
            
            if (!canUploadLarge && !canDownloadLarge) {
                clientHandler.getManager().addLog("File size (" + fileSize + " bytes) exceeds user limit (" + maxSizeBytes + " bytes) and user lacks large file permissions");
                return false;
            }
        }
        
        return true;
    }
    
    public void logPermissionDenied(String operation, String reason) {
        clientHandler.getManager().addLog("Permission denied for " + operation + " - User: " + clientHandler.getCurrentUsername() + " - Reason: " + reason);
    }
}
