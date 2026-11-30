package com.example.ftp_09_14_20225.managers;

import java.io.*;
import java.net.*;
import java.util.*;
import java.text.SimpleDateFormat;
import com.example.ftp_09_14_20225.handlers.FtpClientConnectionHandler;
import com.example.ftp_09_14_20225.SimpleFtpServer;
import com.example.ftp_09_14_20225.managers.FtpUserPermissionControlSystem;

/**
 * FTP File Operations Manager
 * Handles all file and directory operations including upload, download, listing, and management
 * Separated for better maintainability, organization, and modular design
 */
public class FtpFileOperationsManager {
    private static final String TAG = "FtpFileOperationsManager";
    
    private FtpClientConnectionHandler clientHandler;
    private FtpUserPermissionControlSystem permissionManager;

    public FtpFileOperationsManager(FtpClientConnectionHandler clientHandler) {
        this.clientHandler = clientHandler;
        this.permissionManager = new FtpUserPermissionControlSystem(clientHandler);
    }

    public void handlePwd() {
        if (!clientHandler.isAuthenticated()) {
            clientHandler.sendResponse("530 Not logged in");
            return;
        }
        clientHandler.sendResponse("257 \"" + clientHandler.getCurrentDir() + "\" is current directory");
    }

    public void handleList() {
        if (!clientHandler.isAuthenticated()) {
            clientHandler.sendResponse("530 Not logged in");
            return;
        }

        // Check read permission
        if (!permissionManager.checkReadPermission()) {
            permissionManager.logPermissionDenied("LIST", "read permission required");
            clientHandler.sendResponse("550 Permission denied - read access not allowed");
            return;
        }

        try {
            File dir = new File(clientHandler.getCurrentDir());
            clientHandler.getManager().addLog("LIST command - checking directory: " + clientHandler.getCurrentDir());
            
            if (!checkDirectoryAccess(dir, "LIST")) {
                clientHandler.sendResponse("550 Directory not found");
                return;
            }

            clientHandler.sendResponse("150 Opening ASCII mode data connection for file list");
            
            // Use passive data connection if available
            if (clientHandler.getPassiveSocket() != null && !clientHandler.getPassiveSocket().isClosed()) {
                try {
                    clientHandler.getManager().addLog("Waiting for data connection on port: " + clientHandler.getPassiveSocket().getLocalPort());
                    clientHandler.getPassiveSocket().setSoTimeout(30000); // 30 seconds timeout
                    Socket dataSocket = clientHandler.wrapDataSocket(clientHandler.getPassiveSocket().accept());
                    if (dataSocket == null) {
                        clientHandler.getManager().addLog("Secure data connection failed for LIST (PROT P)");
                        clientHandler.sendResponse("425 Cannot open secure data connection");
                        return;
                    }
                    dataSocket.setSoTimeout(30000); // 30s timeout anti-slowloris
                    clientHandler.getManager().addLog("Data connection established");
                    
                    dataSocket.setTcpNoDelay(true);
                    dataSocket.setKeepAlive(true);
                    
                    PrintWriter dataWriter = new PrintWriter(dataSocket.getOutputStream(), true);
                    File[] files = getDirectoryFiles(dir);
                    clientHandler.getManager().addLog("Found " + files.length + " files in directory (after filtering)");
                    
                    for (File file : files) {
                        try {
                            String listing = formatFileListing(file);
                            dataWriter.println(listing);
                            dataWriter.flush();
                        } catch (Exception e) {
                            clientHandler.getManager().addLog("Error formatting file listing for: " + file.getName() + " - " + e.getMessage());
                        }
                    }
                    
                    dataWriter.close();
                    dataSocket.close();
                    clientHandler.sendResponse("226 Transfer complete");
                    
                } catch (java.net.SocketTimeoutException e) {
                    clientHandler.getManager().addLog("Data connection timeout - falling back to control connection");
                    sendDirectoryListingThroughControl(dir);
                } catch (IOException e) {
                    clientHandler.getManager().addLog("Error in data connection: " + e.getMessage());
                    sendDirectoryListingThroughControl(dir);
                } finally {
                    try {
                        if (clientHandler.getPassiveSocket() != null && !clientHandler.getPassiveSocket().isClosed()) {
                            clientHandler.getPassiveSocket().close();
                            clientHandler.setPassiveSocket(null);
                        }
                    } catch (Exception e) {
                        clientHandler.getManager().addLog("Error closing passive socket: " + e.getMessage());
                    }
                }
            } else {
                clientHandler.getManager().addLog("No passive data connection available - using control connection");
                sendDirectoryListingThroughControl(dir);
            }
            
        } catch (Exception e) {
            clientHandler.getManager().addLog("Error in LIST command: " + e.getMessage());
            clientHandler.sendResponse("550 Error listing directory: " + e.getMessage());
        }
    }

    public void handleMlsd() {
        if (!clientHandler.isAuthenticated()) {
            clientHandler.sendResponse("530 Not logged in");
            return;
        }

        if (!permissionManager.checkReadPermission()) {
            permissionManager.logPermissionDenied("MLSD", "read permission required");
            clientHandler.sendResponse("550 Permission denied - read access not allowed");
            return;
        }

        try {
            File dir = new File(clientHandler.getCurrentDir());
            clientHandler.getManager().addLog("MLSD command - checking directory: " + clientHandler.getCurrentDir());
            
            if (!checkDirectoryAccess(dir, "MLSD")) {
                clientHandler.sendResponse("550 Directory not found");
                return;
            }

            clientHandler.sendResponse("150 Opening ASCII mode data connection for MLSD");
            
            if (clientHandler.getPassiveSocket() != null && !clientHandler.getPassiveSocket().isClosed()) {
                try {
                    clientHandler.getManager().addLog("Waiting for MLSD data connection on port: " + clientHandler.getPassiveSocket().getLocalPort());
                    clientHandler.getPassiveSocket().setSoTimeout(30000);
                    Socket dataSocket = clientHandler.wrapDataSocket(clientHandler.getPassiveSocket().accept());
                    if (dataSocket == null) {
                        clientHandler.getManager().addLog("Secure data connection failed for MLSD (PROT P)");
                        clientHandler.sendResponse("425 Cannot open secure data connection");
                        return;
                    }
                    dataSocket.setSoTimeout(30000);
                    clientHandler.getManager().addLog("MLSD Data connection established");
                    
                    dataSocket.setTcpNoDelay(true);
                    dataSocket.setKeepAlive(true);
                    
                    PrintWriter dataWriter = new PrintWriter(dataSocket.getOutputStream(), true);
                    File[] files = getDirectoryFiles(dir);
                    
                    for (File file : files) {
                        try {
                            String listing = formatMlsdListing(file);
                            dataWriter.println(listing);
                            dataWriter.flush();
                        } catch (Exception e) {
                            clientHandler.getManager().addLog("Error formatting MLSD listing for: " + file.getName() + " - " + e.getMessage());
                        }
                    }
                    
                    dataWriter.close();
                    dataSocket.close();
                    clientHandler.sendResponse("226 Transfer complete");
                    
                } catch (java.net.SocketTimeoutException e) {
                    clientHandler.getManager().addLog("MLSD Data connection timeout - falling back to control connection");
                    sendMlsdDirectoryListingThroughControl(dir);
                } catch (IOException e) {
                    clientHandler.getManager().addLog("Error in MLSD data connection: " + e.getMessage());
                    sendMlsdDirectoryListingThroughControl(dir);
                } finally {
                    try {
                        if (clientHandler.getPassiveSocket() != null && !clientHandler.getPassiveSocket().isClosed()) {
                            clientHandler.getPassiveSocket().close();
                            clientHandler.setPassiveSocket(null);
                        }
                    } catch (Exception e) {
                        clientHandler.getManager().addLog("Error closing passive socket: " + e.getMessage());
                    }
                }
            } else {
                clientHandler.getManager().addLog("No passive data connection available for MLSD - using control connection");
                sendMlsdDirectoryListingThroughControl(dir);
            }
            
        } catch (Exception e) {
            clientHandler.getManager().addLog("Error in MLSD command: " + e.getMessage());
            clientHandler.sendResponse("550 Error listing directory: " + e.getMessage());
        }
    }

    public void handleNlst() {
        if (!clientHandler.isAuthenticated()) {
            clientHandler.sendResponse("530 Not logged in");
            return;
        }

        if (!permissionManager.checkReadPermission()) {
            permissionManager.logPermissionDenied("NLST", "read permission required");
            clientHandler.sendResponse("550 Permission denied - read access not allowed");
            return;
        }

        try {
            File dir = new File(clientHandler.getCurrentDir());
            clientHandler.getManager().addLog("NLST command - checking directory: " + clientHandler.getCurrentDir());
            
            if (!checkDirectoryAccess(dir, "NLST")) {
                clientHandler.sendResponse("550 Directory not found");
                return;
            }

            clientHandler.sendResponse("150 Opening ASCII mode data connection for file list");
            
            File[] files = getDirectoryFiles(dir);
            clientHandler.getManager().addLog("Found " + files.length + " files in directory (after filtering)");
            for (File file : files) {
                try {
                    clientHandler.sendResponse(file.getName());
                } catch (Exception e) {
                    clientHandler.getManager().addLog("Error sending filename for: " + file.getName() + " - " + e.getMessage());
                }
            }
            
            clientHandler.sendResponse("226 Transfer complete");
            
        } catch (Exception e) {
            clientHandler.getManager().addLog("Error in NLST command: " + e.getMessage());
            clientHandler.sendResponse("550 Error listing directory: " + e.getMessage());
        }
    }

    public void handleCwd(String[] parts) {
        if (!clientHandler.isAuthenticated()) {
            clientHandler.sendResponse("530 Not logged in");
            return;
        }

        if (clientHandler.getCurrentUser() != null && !clientHandler.getCurrentUser().canAccessPath(clientHandler.getCurrentDir())) {
            clientHandler.getManager().addLog("CWD blocked - user " + clientHandler.getCurrentUsername() + " does not have access to current directory");
            clientHandler.sendResponse("550 Permission denied - access not allowed");
            return;
        }

        if (parts.length < 2) {
            clientHandler.sendResponse("501 Syntax error in parameters");
            return;
        }

        String commandLine = String.join(" ", parts);
        String newPath = commandLine.substring(4).trim();
        
        // Decode URL encoded characters
        try {
            String originalPath = newPath;
            while (newPath.contains("%")) {
                String decoded = java.net.URLDecoder.decode(newPath, "UTF-8");
                if (decoded.equals(newPath)) break;
                newPath = decoded;
            }
            clientHandler.getManager().addLog("URL decoded: '" + originalPath + "' -> '" + newPath + "'");
        } catch (Exception e) {
            clientHandler.getManager().addLog("Error decoding URL: " + e.getMessage());
        }
        
        newPath = newPath.replaceAll("\"", "").replaceAll("'", "");
        newPath = newPath.trim().replaceAll("/+", "/");
        if (newPath.length() > 1 && newPath.endsWith("/")) {
            newPath = newPath.substring(0, newPath.length() - 1);
        }
        
        if (isPathTraversalAttempt(newPath)) {
            clientHandler.getManager().addLog("CWD blocked - path traversal attempt detected: " + newPath);
            clientHandler.sendResponse("550 Directory not found");
            return;
        }
        
        File newDir = resolvePath(newPath);

        clientHandler.getManager().addLog("CWD command - trying to change to: '" + newPath + "'");
        clientHandler.getManager().addLog("Full path: " + newDir.getAbsolutePath());

        if (!checkDirectoryAccess(newDir, "CWD")) {
            clientHandler.getManager().addLog("Directory access check failed for: " + newDir.getAbsolutePath());
            clientHandler.sendResponse("550 Directory not found");
            return;
        }

        clientHandler.setCurrentDir(newDir.getAbsolutePath());
        clientHandler.getManager().addLog("CWD successful - new current directory: " + clientHandler.getCurrentDir());
        clientHandler.sendResponse("250 CWD command successful");
    }

    public void handleRetr(String[] parts) {
        if (!clientHandler.isAuthenticated()) {
            clientHandler.sendResponse("530 Not logged in");
            return;
        }

        if (!permissionManager.checkDownloadPermission()) {
            permissionManager.logPermissionDenied("RETR", "download permission required");
            clientHandler.sendResponse("550 Permission denied - download access not allowed");
            return;
        }

        if (parts.length > 1) {
            File file = new File(clientHandler.getCurrentDir(), parts[1]);
            if (file.exists() && file.isFile()) {
                if (!permissionManager.checkFileSizeLimit(file)) {
                    clientHandler.sendResponse("550 File too large - exceeds user limit");
                    return;
                }
            }
        }

        if (parts.length < 2) {
            clientHandler.sendResponse("501 Syntax error in parameters");
            return;
        }

        String filename = parts[1];
        
        try {
            filename = java.net.URLDecoder.decode(filename, "UTF-8");
        } catch (Exception e) {
            clientHandler.getManager().addLog("Error decoding filename URL: " + e.getMessage());
        }
        
        if (isPathTraversalAttempt(filename)) {
            clientHandler.getManager().addLog("RETR blocked - path traversal attempt detected: " + filename);
            clientHandler.sendResponse("550 File not found");
            return;
        }
        
        File file = new File(clientHandler.getCurrentDir(), filename);
        
        if (!file.exists() || !file.isFile() || 
            !isSafePath(file)) {
            clientHandler.sendResponse("550 File not found");
            return;
        }

        clientHandler.sendResponse("150 Opening BINARY mode data connection for " + filename);
        
        if (clientHandler.getPassiveSocket() != null && !clientHandler.getPassiveSocket().isClosed()) {
            try {
                clientHandler.getManager().addLog("Sending file: " + filename);
                Socket dataSocket = clientHandler.wrapDataSocket(clientHandler.getPassiveSocket().accept());
                if (dataSocket == null) {
                    clientHandler.getManager().addLog("Secure data connection failed for RETR (PROT P)");
                    clientHandler.sendResponse("425 Cannot open secure data connection");
                    return;
                }
                dataSocket.setSoTimeout(30000);
                
                java.io.FileInputStream fileInputStream = new java.io.FileInputStream(file);
                java.io.OutputStream dataOutputStream = dataSocket.getOutputStream();
                
                byte[] buffer = new byte[8192];
                int bytesRead;
                long totalBytes = 0;
                long fileSize = file.length();
                
                while ((bytesRead = fileInputStream.read(buffer)) != -1) {
                    dataOutputStream.write(buffer, 0, bytesRead);
                    totalBytes += bytesRead;
                    
                    if (fileSize > 1024 * 1024) {
                        int progress = (int) ((totalBytes * 100) / fileSize);
                        if (progress % 10 == 0) {
                            clientHandler.getManager().addLog("Transfer progress: " + progress + "% (" + totalBytes + "/" + fileSize + " bytes)");
                        }
                    }
                }
                
                fileInputStream.close();
                dataOutputStream.close();
                dataSocket.close();
                
                if (totalBytes == fileSize) {
                    clientHandler.getManager().addLog("File sent successfully: " + filename + " (" + totalBytes + " bytes)");
                    clientHandler.sendResponse("226 Transfer complete");
                } else {
                    clientHandler.getManager().addLog("File transfer incomplete: " + filename + " (expected: " + fileSize + ", sent: " + totalBytes + ")");
                    clientHandler.sendResponse("426 Transfer incomplete");
                }
                
            } catch (Exception e) {
                clientHandler.getManager().addLog("Error sending file: " + e.getMessage());
                clientHandler.sendResponse("426 Connection closed; transfer aborted");
            }
        } else {
            clientHandler.getManager().addLog("No data connection available for file transfer");
            clientHandler.sendResponse("425 Can't open data connection");
        }
    }

    public void handleStor(String[] parts) {
        if (!clientHandler.isAuthenticated()) {
            clientHandler.sendResponse("530 Not logged in");
            return;
        }

        if (!permissionManager.checkWritePermission()) {
            permissionManager.logPermissionDenied("STOR", "write permission required");
            clientHandler.sendResponse("550 Permission denied - write access not allowed");
            return;
        }

        if (parts.length < 2) {
            clientHandler.sendResponse("501 Syntax error in parameters");
            return;
        }

        String filename = parts[1];
        
        try {
            filename = java.net.URLDecoder.decode(filename, "UTF-8");
        } catch (Exception e) {
            clientHandler.getManager().addLog("Error decoding filename URL: " + e.getMessage());
        }
        
        if (isPathTraversalAttempt(filename)) {
            clientHandler.getManager().addLog("STOR blocked - path traversal attempt detected: " + filename);
            clientHandler.sendResponse("550 Permission denied");
            return;
        }
        
        File file = new File(clientHandler.getCurrentDir(), filename);
        
        clientHandler.getManager().addLog("STOR command - trying to create file: " + filename);
        clientHandler.getManager().addLog("Full path: " + file.getAbsolutePath());
        
        if (!isSafePath(file)) {
            clientHandler.getManager().addLog("STOR failed - path outside root directory");
            clientHandler.sendResponse("550 Permission denied");
            return;
        }
        
        File parentDir = file.getParentFile();
        if (parentDir != null && !parentDir.canWrite()) {
            clientHandler.getManager().addLog("STOR failed - parent directory not writable: " + parentDir.getAbsolutePath());
            clientHandler.sendResponse("550 Permission denied - parent directory not writable");
            return;
        }

        clientHandler.sendResponse("150 Opening BINARY mode data connection for " + filename);
        
        if (clientHandler.getPassiveSocket() != null && !clientHandler.getPassiveSocket().isClosed()) {
            File tempPartFile = new File(file.getParentFile(), "." + file.getName() + "_" + System.currentTimeMillis() + ".part");
            java.io.FileOutputStream fileOutputStream = null;
            java.io.InputStream dataInputStream = null;
            Socket dataSocket = null;
            try {
                clientHandler.getManager().addLog("Receiving file: " + filename);
                dataSocket = clientHandler.wrapDataSocket(clientHandler.getPassiveSocket().accept());
                if (dataSocket == null) {
                    clientHandler.getManager().addLog("Secure data connection failed for STOR (PROT P)");
                    clientHandler.sendResponse("425 Cannot open secure data connection");
                    return;
                }
                dataSocket.setSoTimeout(30000);
                
                fileOutputStream = new java.io.FileOutputStream(tempPartFile);
                dataInputStream = dataSocket.getInputStream();
                
                byte[] buffer = new byte[8192];
                int bytesRead;
                long totalBytes = 0;
                long startTime = System.currentTimeMillis();

                long maxBytes = clientHandler.getCurrentUser() != null ? (long) clientHandler.getCurrentUser().getMaxFileSize() * 1024 * 1024 : 0;
                boolean isUnlimited = clientHandler.getCurrentUser() != null && 
                    (clientHandler.getCurrentUser().getMaxFileSize() <= 0 || 
                     clientHandler.getCurrentUser().hasPermission("UploadLargeFile") || 
                     clientHandler.getCurrentUser().hasPermission("LargeFile"));
                
                while ((bytesRead = dataInputStream.read(buffer)) != -1) {
                    fileOutputStream.write(buffer, 0, bytesRead);
                    totalBytes += bytesRead;

                    if (!isUnlimited && maxBytes > 0 && totalBytes > maxBytes) {
                        fileOutputStream.close();
                        dataInputStream.close();
                        dataSocket.close();
                        if (tempPartFile.exists()) tempPartFile.delete();
                        clientHandler.getManager().addLog("STOR aborted: file exceeds user limit of " + clientHandler.getCurrentUser().getMaxFileSize() + "MB");
                        clientHandler.sendResponse("552 Requested file action aborted; file size exceeds user limit");
                        return;
                    }
                    
                    if (totalBytes > 1024 * 1024) {
                        long elapsedTime = System.currentTimeMillis() - startTime;
                        if (elapsedTime > 0) {
                            long speed = (totalBytes * 1000) / elapsedTime;
                            clientHandler.getManager().addLog("Receiving: " + totalBytes + " bytes at " + (speed / 1024) + " KB/s");
                        }
                    }
                }
                
                fileOutputStream.flush();
                fileOutputStream.close();
                dataInputStream.close();
                dataSocket.close();
                
                // Atomic rename from staging .part file to target destination
                if (file.exists()) {
                    file.delete();
                }
                boolean renamed = tempPartFile.renameTo(file);

                if (renamed && file.exists() && file.length() == totalBytes && totalBytes > 0) {
                    clientHandler.getManager().addLog("File received successfully: " + filename + " (" + totalBytes + " bytes)");
                    // Notify Android MediaStore so media shows immediately in Gallery
                    android.content.Context ctx = clientHandler.getManager() != null ? clientHandler.getManager().getContext() : null;
                    if (ctx != null) {
                        android.media.MediaScannerConnection.scanFile(ctx, new String[]{file.getAbsolutePath()}, null, null);
                    }
                    clientHandler.sendResponse("226 Transfer complete");
                } else {
                    if (tempPartFile.exists()) tempPartFile.delete();
                    clientHandler.getManager().addLog("File receive failed: " + filename + " (size: " + totalBytes + ")");
                    clientHandler.sendResponse("426 Transfer incomplete");
                }
                
            } catch (Exception e) {
                if (fileOutputStream != null) {
                    try { fileOutputStream.close(); } catch (Exception ignored) {}
                }
                if (dataInputStream != null) {
                    try { dataInputStream.close(); } catch (Exception ignored) {}
                }
                if (dataSocket != null && !dataSocket.isClosed()) {
                    try { dataSocket.close(); } catch (Exception ignored) {}
                }
                if (tempPartFile.exists()) {
                    tempPartFile.delete();
                }
                clientHandler.getManager().addLog("Error receiving file: " + e.getMessage());
                clientHandler.sendResponse("426 Connection closed; transfer aborted");
            }
        } else {
            clientHandler.getManager().addLog("No data connection available for file transfer");
            clientHandler.sendResponse("425 Can't open data connection");
        }
    }

    public void handlePasv() {
        try {
            if (clientHandler.getPassiveSocket() != null && !clientHandler.getPassiveSocket().isClosed()) {
                clientHandler.getPassiveSocket().close();
            }
            
            ServerSocket passiveSocket = null;
            // Attempt to bind to defined PASV port range (50000 - 50050)
            int startPort = 50000;
            int endPort = 50050;
            for (int port = startPort; port <= endPort; port++) {
                try {
                    passiveSocket = new ServerSocket(port);
                    break;
                } catch (IOException ignored) {
                    // Port in use, try next in range
                }
            }
            
            // Fallback to system-assigned ephemeral port if pool is busy
            if (passiveSocket == null) {
                passiveSocket = new ServerSocket(0);
            }
            int dataPort = passiveSocket.getLocalPort();
            
            passiveSocket.setReuseAddress(true);
            passiveSocket.setSoTimeout(60000);
            passiveSocket.setReceiveBufferSize(65536);
            
            String activeIp = clientHandler.getExternalIpAddress();
            if (clientHandler.getSocket() != null && clientHandler.getSocket().getLocalAddress() != null) {
                String localIp = clientHandler.getSocket().getLocalAddress().getHostAddress();
                if (localIp != null && !localIp.equals("0.0.0.0") && !localIp.equals("127.0.0.1") && localIp.contains(".")) {
                    activeIp = localIp;
                }
            }
            String[] ipParts = activeIp.split("\\.");
            String ipFormat = String.join(",", ipParts);
            
            int portHigh = dataPort >> 8;
            int portLow = dataPort & 0xFF;
            
            String response = String.format("227 Entering Passive Mode (%s,%d,%d)", 
                ipFormat, portHigh, portLow);
            clientHandler.sendResponse(response);
            
            clientHandler.getManager().addLog("PASV mode - data port: " + dataPort + " (timeout: 60s) on IP: " + activeIp);
            clientHandler.setPassiveSocket(passiveSocket);
            
        } catch (IOException e) {
            clientHandler.getManager().addLog("Error creating passive socket: " + e.getMessage());
            clientHandler.sendResponse("425 Can't open data connection");
        }
    }

    public void handlePort(String[] parts) {
        if (!clientHandler.isAuthenticated()) {
            clientHandler.sendResponse("530 Not logged in");
            return;
        }

        if (parts.length < 2) {
            clientHandler.sendResponse("501 Syntax error in parameters");
            return;
        }
        
        String[] addressParts = parts[1].split(",");
        if (addressParts.length != 6) {
            clientHandler.sendResponse("501 Syntax error in parameters");
            return;
        }
        
        try {
            String clientIp = String.join(".", 
                addressParts[0], addressParts[1], addressParts[2], addressParts[3]);
            int clientPort = (Integer.parseInt(addressParts[4]) << 8) + 
                            Integer.parseInt(addressParts[5]);

            String peerIp = clientHandler.getSocket().getInetAddress().getHostAddress();
            
            // RFC 2577 Anti-Bounce Protection: Ensure client only requests connection back to itself
            if (!clientIp.equals(peerIp) && !clientIp.equals("127.0.0.1")) {
                clientHandler.getManager().addLog("🔒 SECURITY: Rejected PORT bounce attack from " + peerIp + " targeting " + clientIp + ":" + clientPort);
                clientHandler.sendResponse("500 Illegal PORT command (FTP bounce rejected)");
                return;
            }

            // Reject privileged ports
            if (clientPort < 1024) {
                clientHandler.getManager().addLog("🔒 SECURITY: Rejected PORT command with privileged port: " + clientPort);
                clientHandler.sendResponse("500 Illegal PORT command (privileged port disallowed)");
                return;
            }
            
            // Inform client that passive mode (PASV) is required on this server
            clientHandler.getManager().addLog("PORT command received from " + peerIp + " - Advising PASV mode");
            clientHandler.sendResponse("502 Command not implemented. Please use PASV mode.");
            
        } catch (NumberFormatException e) {
            clientHandler.sendResponse("501 Syntax error in parameters");
        }
    }

    public void handleCdup() {
        if (!clientHandler.isAuthenticated()) {
            clientHandler.sendResponse("530 Not logged in");
            return;
        }
        
        File parentDir = new File(clientHandler.getCurrentDir()).getParentFile();
        if (parentDir != null && parentDir.exists() && parentDir.isDirectory() &&
            isSafePath(parentDir)) {
            clientHandler.setCurrentDir(parentDir.getAbsolutePath());
            clientHandler.sendResponse("250 CDUP command successful");
        } else {
            clientHandler.sendResponse("550 Directory not found");
        }
    }

    public void handleMkd(String[] parts) {
        if (!clientHandler.isAuthenticated()) {
            clientHandler.sendResponse("530 Not logged in");
            return;
        }

        if (!permissionManager.checkCreateDirectoryPermission()) {
            permissionManager.logPermissionDenied("MKD", "create directory permission required");
            clientHandler.sendResponse("550 Permission denied - create directory access not allowed");
            return;
        }
        
        if (parts.length < 2) {
            clientHandler.sendResponse("501 Syntax error in parameters");
            return;
        }
        
        String dirName = parts[1];
        File newDir = new File(clientHandler.getCurrentDir(), dirName);
        
        clientHandler.getManager().addLog("MKD command - trying to create: " + dirName);
        
        if (!isSafePath(newDir)) {
            clientHandler.getManager().addLog("MKD failed - path outside root directory");
            clientHandler.sendResponse("550 Permission denied");
            return;
        }
        
        if (newDir.exists()) {
            clientHandler.getManager().addLog("MKD failed - directory already exists");
            clientHandler.sendResponse("550 Directory already exists");
            return;
        }
        
        File parentDir = newDir.getParentFile();
        if (parentDir != null && !parentDir.canWrite()) {
            clientHandler.getManager().addLog("MKD failed - parent directory not writable: " + parentDir.getAbsolutePath());
            clientHandler.sendResponse("550 Permission denied - parent directory not writable");
            return;
        }
        
        try {
            if (newDir.mkdir()) {
                clientHandler.getManager().addLog("Directory created successfully: " + newDir.getAbsolutePath());
                clientHandler.sendResponse("257 \"" + dirName + "\" created");
            } else {
                clientHandler.getManager().addLog("MKD failed - mkdir() returned false");
                clientHandler.sendResponse("550 Failed to create directory");
            }
        } catch (Exception e) {
            clientHandler.getManager().addLog("MKD failed with exception: " + e.getMessage());
            clientHandler.sendResponse("550 Failed to create directory: " + e.getMessage());
        }
    }

    public void handleRmd(String[] parts) {
        if (!clientHandler.isAuthenticated()) {
            clientHandler.sendResponse("530 Not logged in");
            return;
        }

        if (!permissionManager.checkDeleteDirectoryPermission()) {
            permissionManager.logPermissionDenied("RMD", "delete directory permission required");
            clientHandler.sendResponse("550 Permission denied - delete directory access not allowed");
            return;
        }
        
        if (parts.length < 2) {
            clientHandler.sendResponse("501 Syntax error in parameters");
            return;
        }
        
        String dirName = parts[1];
        File dir = new File(clientHandler.getCurrentDir(), dirName);
        
        if (!isSafePath(dir)) {
            clientHandler.sendResponse("550 Permission denied");
            return;
        }
        
        if (!dir.exists()) {
            clientHandler.sendResponse("550 Directory not found");
            return;
        }
        
        if (!dir.isDirectory()) {
            clientHandler.sendResponse("550 Not a directory");
            return;
        }
        
        if (dir.delete()) {
            clientHandler.getManager().addLog("Directory removed: " + dir.getAbsolutePath());
            clientHandler.sendResponse("250 Directory removed");
        } else {
            clientHandler.getManager().addLog("Failed to remove directory: " + dir.getAbsolutePath());
            clientHandler.sendResponse("550 Failed to remove directory");
        }
    }

    public void handleRnfr(String[] parts) {
        if (!clientHandler.isAuthenticated()) {
            clientHandler.sendResponse("530 Not logged in");
            return;
        }

        if (!permissionManager.checkRenamePermission()) {
            permissionManager.logPermissionDenied("RNFR", "rename permission required");
            clientHandler.sendResponse("550 Permission denied - rename access not allowed");
            return;
        }

        if (parts.length < 2) {
            clientHandler.sendResponse("501 Syntax error in parameters");
            return;
        }

        String filename = parts[1];
        try {
            filename = java.net.URLDecoder.decode(filename, "UTF-8");
        } catch (Exception e) {
            // Ignore
        }

        File file = new File(clientHandler.getCurrentDir(), filename);
        if (!isSafePath(file)) {
            clientHandler.sendResponse("550 Permission denied");
            return;
        }

        if (!file.exists()) {
            clientHandler.sendResponse("550 File or directory not found");
            return;
        }

        clientHandler.setRenameTargetFile(file);
        clientHandler.sendResponse("350 File or directory exists, ready for destination name");
    }

    public void handleRnto(String[] parts) {
        if (!clientHandler.isAuthenticated()) {
            clientHandler.sendResponse("530 Not logged in");
            return;
        }

        if (!permissionManager.checkRenamePermission()) {
            permissionManager.logPermissionDenied("RNTO", "rename permission required");
            clientHandler.sendResponse("550 Permission denied - rename access not allowed");
            return;
        }

        if (clientHandler.getRenameTargetFile() == null) {
            clientHandler.sendResponse("503 Bad sequence of commands (RNFR required before RNTO)");
            return;
        }

        if (parts.length < 2) {
            clientHandler.sendResponse("501 Syntax error in parameters");
            return;
        }

        String newFilename = parts[1];
        try {
            newFilename = java.net.URLDecoder.decode(newFilename, "UTF-8");
        } catch (Exception e) {
            // Ignore
        }

        File destFile = new File(clientHandler.getCurrentDir(), newFilename);
        if (!isSafePath(destFile)) {
            clientHandler.sendResponse("550 Permission denied");
            clientHandler.setRenameTargetFile(null); // Clear state
            return;
        }

        if (clientHandler.getRenameTargetFile().renameTo(destFile)) {
            clientHandler.getManager().addLog("Renamed " + clientHandler.getRenameTargetFile().getAbsolutePath() + " to " + destFile.getAbsolutePath());
            clientHandler.sendResponse("250 Rename successful");
        } else {
            clientHandler.getManager().addLog("Failed to rename " + clientHandler.getRenameTargetFile().getAbsolutePath());
            clientHandler.sendResponse("553 Rename failed");
        }
        
        clientHandler.setRenameTargetFile(null); // Clear state after attempt
    }

    public void handleDele(String[] parts) {
        if (!clientHandler.isAuthenticated()) {
            clientHandler.sendResponse("530 Not logged in");
            return;
        }

        if (!permissionManager.checkDeletePermission()) {
            permissionManager.logPermissionDenied("DELE", "delete permission required");
            clientHandler.sendResponse("550 Permission denied - delete access not allowed");
            return;
        }
        
        if (parts.length < 2) {
            clientHandler.sendResponse("501 Syntax error in parameters");
            return;
        }
        
        String fileName = parts[1];
        File file = new File(clientHandler.getCurrentDir(), fileName);
        
        if (!isSafePath(file)) {
            clientHandler.sendResponse("550 Permission denied");
            return;
        }
        
        if (!file.exists()) {
            clientHandler.sendResponse("550 File not found");
            return;
        }
        
        if (!file.isFile()) {
            clientHandler.sendResponse("550 Not a file");
            return;
        }
        
        if (file.delete()) {
            clientHandler.getManager().addLog("File deleted: " + file.getAbsolutePath());
            clientHandler.sendResponse("250 File deleted");
        } else {
            clientHandler.getManager().addLog("Failed to delete file: " + file.getAbsolutePath());
            clientHandler.sendResponse("550 Failed to delete file");
        }
    }

    public void handleSize(String[] parts) {
        if (!clientHandler.isAuthenticated()) {
            clientHandler.sendResponse("530 Not logged in");
            return;
        }
        
        if (parts.length < 2) {
            clientHandler.sendResponse("501 Syntax error in parameters");
            return;
        }
        
        String fileName = parts[1];
        try {
            fileName = java.net.URLDecoder.decode(fileName, "UTF-8");
        } catch (Exception ignored) {}

        if (isPathTraversalAttempt(fileName)) {
            clientHandler.sendResponse("550 File not found");
            return;
        }

        File file = new File(clientHandler.getCurrentDir(), fileName);
        if (!isSafePath(file)) {
            clientHandler.sendResponse("550 Permission denied");
            return;
        }
        
        if (file.exists() && file.isFile()) {
            clientHandler.sendResponse("213 " + file.length());
        } else {
            clientHandler.sendResponse("550 File not found");
        }
    }

    public void handleMdtm(String[] parts) {
        if (!clientHandler.isAuthenticated()) {
            clientHandler.sendResponse("530 Not logged in");
            return;
        }
        
        if (parts.length < 2) {
            clientHandler.sendResponse("501 Syntax error in parameters");
            return;
        }
        
        String fileName = parts[1];
        try {
            fileName = java.net.URLDecoder.decode(fileName, "UTF-8");
        } catch (Exception ignored) {}

        if (isPathTraversalAttempt(fileName)) {
            clientHandler.sendResponse("550 File not found");
            return;
        }

        File file = new File(clientHandler.getCurrentDir(), fileName);
        if (!isSafePath(file)) {
            clientHandler.sendResponse("550 Permission denied");
            return;
        }
        
        if (file.exists()) {
            long lastModified = file.lastModified();
            SimpleDateFormat sdf = new SimpleDateFormat("yyyyMMddHHmmss", Locale.US);
            sdf.setTimeZone(TimeZone.getTimeZone("UTC"));
            String dateStr = sdf.format(new Date(lastModified));
            clientHandler.sendResponse("213 " + dateStr);
        } else {
            clientHandler.sendResponse("550 File not found");
        }
    }

    // Helper methods
    private void sendDirectoryListingThroughControl(File dir) {
        try {
            File[] files = getDirectoryFiles(dir);
            clientHandler.getManager().addLog("Found " + files.length + " files in directory (after filtering)");
            for (File file : files) {
                try {
                    String listing = formatFileListing(file);
                    clientHandler.sendResponse(listing);
                } catch (Exception e) {
                    clientHandler.getManager().addLog("Error formatting file listing for: " + file.getName() + " - " + e.getMessage());
                }
            }
            clientHandler.sendResponse("226 Transfer complete");
        } catch (Exception e) {
            clientHandler.getManager().addLog("Error sending directory listing: " + e.getMessage());
            clientHandler.sendResponse("426 Connection closed; transfer aborted");
        }
    }

    private boolean checkDirectoryAccess(File dir, String operation) {
        clientHandler.getManager().addLog(operation + " - checking directory: " + dir.getAbsolutePath());
        
        if (!dir.exists()) {
            clientHandler.getManager().addLog(operation + " failed - directory does not exist: " + dir.getAbsolutePath());
            return false;
        }
        
        if (!dir.isDirectory()) {
            clientHandler.getManager().addLog(operation + " failed - path is not a directory: " + dir.getAbsolutePath());
            return false;
        }
        
        if (!isSafePath(dir)) {
            clientHandler.getManager().addLog(operation + " failed - path outside root directory: " + dir.getAbsolutePath() + " (root: " + clientHandler.getRootPath() + ")");
            return false;
        }
        
        clientHandler.getManager().addLog(operation + " - directory access granted: " + dir.getAbsolutePath());
        return true;
    }

    private File[] getDirectoryFiles(File dir) {
        try {
            File[] files = dir.listFiles();
            if (files == null) {
                clientHandler.getManager().addLog("Directory listing returned null for: " + dir.getAbsolutePath() + " (likely Android restriction)");
                return new File[0];
            }
            
            clientHandler.getManager().addLog("Raw directory listing found " + files.length + " items in: " + dir.getAbsolutePath());
            
            boolean enableFiltering = SimpleFtpServer.isFilteringEnabled();
            clientHandler.getManager().addLog("Filtering enabled: " + enableFiltering);
            
            if (!enableFiltering) {
                clientHandler.getManager().addLog("Showing ALL files - filtering disabled");
                return files;
            }
            
            java.util.List<File> filteredFiles = new java.util.ArrayList<>();
            for (File file : files) {
                try {
                    String fileName = file.getName();
                    
                    if (!fileName.equals("lost+found") &&
                        !fileName.equals("proc") &&
                        !fileName.equals("sys") &&
                        !fileName.equals("dev") &&
                        !fileName.equals("acct") &&
                        !fileName.equals("mnt") &&
                        !fileName.equals("root")) {
                        filteredFiles.add(file);
                    } else {
                        clientHandler.getManager().addLog("Filtered out dangerous system file: " + fileName);
                    }
                } catch (Exception e) {
                    clientHandler.getManager().addLog("Error processing file: " + file.getName() + " - " + e.getMessage());
                }
            }
            
            clientHandler.getManager().addLog("Final filtered list contains " + filteredFiles.size() + " items");
            return filteredFiles.toArray(new File[0]);
        } catch (Exception e) {
            clientHandler.getManager().addLog("Error getting directory files: " + e.getMessage());
            return new File[0];
        }
    }

    private String formatFileListing(File file) {
        try {
            StringBuilder sb = new StringBuilder();
            
            if (file.isDirectory()) {
                sb.append("drwxrwxrwx");
            } else {
                sb.append("-rwxrwxrwx");
            }
            
            sb.append(" 1");
            sb.append(" user group");
            
            long fileSize = 0;
            try {
                fileSize = file.length();
            } catch (Exception e) {
                clientHandler.getManager().addLog("Error getting file size for: " + file.getName() + " - " + e.getMessage());
            }
            sb.append(String.format(" %8d", fileSize));
            
            try {
                SimpleDateFormat sdf = new SimpleDateFormat("MMM dd HH:mm");
                sb.append(" ").append(sdf.format(new Date(file.lastModified())));
            } catch (Exception e) {
                clientHandler.getManager().addLog("Error getting file date for: " + file.getName() + " - " + e.getMessage());
                sb.append(" Jan 01 00:00");
            }
            
            try {
                String fileName = file.getName();
                fileName = fileName.replaceAll("[\\r\\n]", "");
                sb.append(" ").append(fileName);
            } catch (Exception e) {
                clientHandler.getManager().addLog("Error getting file name - " + e.getMessage());
                sb.append(" unknown");
            }
            
            return sb.toString();
        } catch (Exception e) {
            clientHandler.getManager().addLog("Error formatting file listing: " + e.getMessage());
            return "-rwxrwxrwx 1 user group 0 Jan 01 00:00 unknown";
        }
    }

    private String formatMlsdListing(File file) {
        try {
            StringBuilder sb = new StringBuilder();
            
            if (file.isDirectory()) {
                sb.append("type=dir;");
            } else {
                sb.append("type=file;");
                long fileSize = file.length();
                sb.append("size=").append(fileSize).append(";");
            }
            
            try {
                SimpleDateFormat sdf = new SimpleDateFormat("yyyyMMddHHmmss");
                sb.append("modify=").append(sdf.format(new Date(file.lastModified()))).append(";");
            } catch (Exception e) {
                // Ignore date formatting errors
            }
            
            sb.append(" ");
            
            try {
                String fileName = file.getName();
                fileName = fileName.replaceAll("[\\r\\n]", "");
                sb.append(fileName);
            } catch (Exception e) {
                sb.append("unknown");
            }
            
            return sb.toString();
        } catch (Exception e) {
            clientHandler.getManager().addLog("Error formatting MLSD listing: " + e.getMessage());
            return "type=file; unknown";
        }
    }

    private void sendMlsdDirectoryListingThroughControl(File dir) {
        try {
            File[] files = getDirectoryFiles(dir);
            for (File file : files) {
                try {
                    String listing = formatMlsdListing(file);
                    clientHandler.sendResponse(listing);
                } catch (Exception e) {
                    clientHandler.getManager().addLog("Error formatting MLSD listing for: " + file.getName() + " - " + e.getMessage());
                }
            }
            clientHandler.sendResponse("226 Transfer complete");
        } catch (Exception e) {
            clientHandler.getManager().addLog("Error sending MLSD directory listing: " + e.getMessage());
            clientHandler.sendResponse("426 Connection closed; transfer aborted");
        }
    }

    private boolean isSafePath(File file) {
        try {
            String canonicalPath = file.getCanonicalPath();
            String rootCanonicalPath = new File(clientHandler.getRootPath()).getCanonicalPath();
            if (canonicalPath.equals(rootCanonicalPath)) return true;
            String rootWithSep = rootCanonicalPath.endsWith(File.separator) ? rootCanonicalPath : rootCanonicalPath + File.separator;
            return canonicalPath.startsWith(rootWithSep);
        } catch (IOException e) {
            clientHandler.getManager().addLog("Path traversal check error: " + e.getMessage());
            return false; // Fail safe
        }
    }

    private boolean isPathTraversalAttempt(String path) {
        return path.contains("..") || 
               path.contains("//") || 
               path.contains("\\") ||
               path.contains("%2e%2e") ||
               path.contains("%2E%2E") ||
               path.contains("..%2f") ||
               path.contains("..%2F") ||
               path.contains("%2e%2e%2f") ||
               path.contains("%2E%2E%2F");
    }
    
    private File resolvePath(String path) {
        File newDir;
        
        if (path.equals("/") || path.equals("") || path.equals("/storage/emulated/0") || path.equals("/storage/emulated/0/")) {
            newDir = new File(clientHandler.getRootPath());
        } else if (path.startsWith("/storage/emulated/0")) {
            newDir = new File(path);
        } else if (path.startsWith("/")) {
            String relativePath = path.substring(1);
            newDir = new File(clientHandler.getRootPath(), relativePath);
        } else {
            newDir = new File(clientHandler.getCurrentDir(), path);
        }
        
        return newDir;
    }
}
