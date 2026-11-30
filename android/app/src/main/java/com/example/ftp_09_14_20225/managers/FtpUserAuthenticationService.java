package com.example.ftp_09_14_20225.managers;

import java.io.*;
import java.net.*;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.TimeUnit;
import java.security.MessageDigest;
import java.nio.charset.StandardCharsets;
import org.json.JSONArray;
import android.content.Context;
import android.database.Cursor;
import android.database.sqlite.SQLiteDatabase;
import android.os.Handler;
import android.os.Looper;
import io.flutter.plugin.common.MethodChannel;
import com.example.ftp_09_14_20225.handlers.FtpClientConnectionHandler;
import com.example.ftp_09_14_20225.models.FtpUserModel;
import com.example.ftp_09_14_20225.SimpleFtpServer;

/**
 * FTP User Authentication Service
 * Handles user login, password validation, and brute force protection
 * Separated for better maintainability, security, and scalability
 */
public class FtpUserAuthenticationService {
    private static final String TAG = "FtpUserAuthenticationService";
    
    private FtpClientConnectionHandler clientHandler;
    private static final Map<String, Integer> failedAttempts = new ConcurrentHashMap<>();
    private static final Map<String, Long> lastAttemptTime = new ConcurrentHashMap<>();

    public FtpUserAuthenticationService(FtpClientConnectionHandler clientHandler) {
        this.clientHandler = clientHandler;
    }

    public void handleUser(String[] parts) {
        if (parts.length > 1) {
            String username = parts[1];
            clientHandler.setCurrentUsername(username);
            clientHandler.getManager().addLog("User login attempt: " + username);
            clientHandler.sendResponse("331 Password required for " + username);
        } else {
            clientHandler.sendResponse("501 Syntax error in parameters");
        }
    }

    public void handlePass(String[] parts) {
        String clientAddress = clientHandler.getSocket().getInetAddress().getHostAddress();
        long currentTime = System.currentTimeMillis();
        
        // Check for brute force attempts
        if (isClientBlocked(clientAddress, currentTime)) {
            clientHandler.getManager().addLog("Client blocked due to too many failed attempts: " + clientAddress);
            clientHandler.sendResponse("530 Too many failed login attempts. Please try again later.");
            return;
        }
        
        if (parts.length > 1 && clientHandler.getCurrentUsername() != null) {
            String password = parts[1];
            Map<String, Object> authResult = null;
            
            // Try dynamic authentication via Flutter MethodChannel first
            MethodChannel authChannel = SimpleFtpServer.getAuthChannel();
            if (authChannel != null) {
                try {
                    Map<String, Object> args = new HashMap<String, Object>();
                    args.put("username", clientHandler.getCurrentUsername());
                    args.put("password", password);
                    
                    CompletableFuture<Map<String, Object>> authFuture = new CompletableFuture<Map<String, Object>>();
                    
                    Handler mainHandler = new Handler(Looper.getMainLooper());
                    mainHandler.post(new Runnable() {
                        @Override
                        public void run() {
                            authChannel.invokeMethod("authenticateUser", args, new MethodChannel.Result() {
                                @Override
                                public void success(Object response) {
                                    authFuture.complete((Map<String, Object>) response);
                                }
                                
                                @Override
                                public void error(String errorCode, String errorMessage, Object errorDetails) {
                                    Map<String, Object> errorResult = new HashMap<String, Object>();
                                    errorResult.put("success", false);
                                    errorResult.put("error", errorMessage);
                                    authFuture.complete(errorResult);
                                }
                                
                                @Override
                                public void notImplemented() {
                                    Map<String, Object> errorResult = new HashMap<String, Object>();
                                    errorResult.put("success", false);
                                    errorResult.put("error", "Authentication not implemented");
                                    authFuture.complete(errorResult);
                                }
                            });
                        }
                    });
                    
                    authResult = authFuture.get(5, TimeUnit.SECONDS);
                } catch (Exception e) {
                    clientHandler.getManager().addLog("MethodChannel auth error: " + e.getMessage() + " - Falling back to SQLite");
                }
            }

            // Direct SQLite fallback when MethodChannel is unavailable or timed out (Flutter in background)
            if (authResult == null || (!Boolean.TRUE.equals(authResult.get("success")) && "Authentication not implemented".equals(authResult.get("error")))) {
                clientHandler.getManager().addLog("Authenticating via SQLite direct fallback for: " + clientHandler.getCurrentUsername());
                authResult = authenticateViaSqlite(clientHandler.getCurrentUsername(), password);
            }

            if (authResult != null && Boolean.TRUE.equals(authResult.get("success"))) {
                Map<String, Object> userData = (Map<String, Object>) authResult.get("user");
                FtpUserModel currentUser = createFtpUserFromMap(userData);
                
                updateUserRootPath(currentUser);
                
                int userConnections = getCurrentUserConnections(clientHandler.getCurrentUsername());
                if (userConnections >= currentUser.getMaxConnections()) {
                    clientHandler.getManager().addLog("Connection rejected - user " + clientHandler.getCurrentUsername() + " has reached max connections: " + currentUser.getMaxConnections());
                    clientHandler.sendResponse("530 Too many connections for this user");
                    return;
                }
                
                clientHandler.setAuthenticated(true);
                clientHandler.setCurrentUser(currentUser);
                
                failedAttempts.remove(clientAddress);
                lastAttemptTime.remove(clientAddress);
                clientHandler.getManager().addLog("User authenticated successfully: " + clientHandler.getCurrentUsername() + " (" + clientAddress + ") - Connections: " + userConnections + "/" + currentUser.getMaxConnections());
                clientHandler.sendResponse("230 User logged in, proceed");
                return;
            } else {
                String error = authResult != null ? (String) authResult.get("error") : "Authentication service not available";
                clientHandler.getManager().addLog("Authentication failed for " + clientHandler.getCurrentUsername() + ": " + error);
                recordFailedAttempt(clientAddress, currentTime);
                clientHandler.sendResponse("530 Login incorrect");
                return;
            }
        } else {
            clientHandler.sendResponse("501 Syntax error in parameters");
        }
    }

    private Map<String, Object> authenticateViaSqlite(String username, String password) {
        Map<String, Object> result = new HashMap<>();
        result.put("success", false);
        try {
            Context ctx = clientHandler.getManager() != null ? clientHandler.getManager().getContext() : null;
            if (ctx == null) {
                result.put("error", "Context unavailable for SQLite auth");
                return result;
            }
            File dbFile = ctx.getDatabasePath("ftp_server.db");
            if (!dbFile.exists()) {
                result.put("error", "Database file does not exist");
                return result;
            }
            SQLiteDatabase db = SQLiteDatabase.openDatabase(
                dbFile.getAbsolutePath(), null, SQLiteDatabase.OPEN_READONLY
            );
            Cursor cursor = db.rawQuery(
                "SELECT id, username, password_hash, password_salt, permissions, root_path, max_connections, max_file_size, is_active FROM users WHERE LOWER(username) = LOWER(?)",
                new String[]{username}
            );
            if (cursor != null && cursor.moveToFirst()) {
                int isActive = cursor.getInt(cursor.getColumnIndexOrThrow("is_active"));
                if (isActive != 1) {
                    cursor.close();
                    db.close();
                    result.put("error", "User is inactive");
                    return result;
                }
                String storedHash = cursor.getString(cursor.getColumnIndexOrThrow("password_hash"));
                String storedSalt = cursor.getString(cursor.getColumnIndexOrThrow("password_salt"));

                boolean passwordMatches = false;
                if (storedSalt == null || storedSalt.isEmpty()) {
                    passwordMatches = MessageDigest.isEqual(
                        password.getBytes(StandardCharsets.UTF_8),
                        storedHash.getBytes(StandardCharsets.UTF_8)
                    );
                } else if (storedHash != null && storedHash.startsWith("pbkdf2_sha256$")) {
                    String[] hashParts = storedHash.split("\\$");
                    if (hashParts.length == 3) {
                        int iterations = Integer.parseInt(hashParts[1]);
                        javax.crypto.SecretKeyFactory skf = javax.crypto.SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256");
                        javax.crypto.spec.PBEKeySpec spec = new javax.crypto.spec.PBEKeySpec(
                            password.toCharArray(),
                            storedSalt.getBytes(StandardCharsets.UTF_8),
                            iterations,
                            256
                        );
                        byte[] dk = skf.generateSecret(spec).getEncoded();
                        StringBuilder hex = new StringBuilder();
                        for (byte b : dk) {
                            hex.append(String.format("%02x", b));
                        }
                        String computed = "pbkdf2_sha256$" + iterations + "$" + hex.toString();
                        passwordMatches = MessageDigest.isEqual(
                            computed.getBytes(StandardCharsets.UTF_8),
                            storedHash.getBytes(StandardCharsets.UTF_8)
                        );
                    }
                } else {
                    MessageDigest md = MessageDigest.getInstance("SHA-256");
                    byte[] digest = md.digest((storedSalt + password).getBytes(StandardCharsets.UTF_8));
                    StringBuilder hex = new StringBuilder();
                    for (byte b : digest) {
                        hex.append(String.format("%02x", b));
                    }
                    passwordMatches = MessageDigest.isEqual(
                        hex.toString().getBytes(StandardCharsets.UTF_8),
                        storedHash.getBytes(StandardCharsets.UTF_8)
                    );
                }

                if (passwordMatches) {
                    Map<String, Object> userData = new HashMap<>();
                    userData.put("id", cursor.getString(cursor.getColumnIndexOrThrow("id")));
                    userData.put("username", cursor.getString(cursor.getColumnIndexOrThrow("username")));
                    userData.put("rootPath", cursor.getString(cursor.getColumnIndexOrThrow("root_path")));
                    userData.put("maxConnections", cursor.getInt(cursor.getColumnIndexOrThrow("max_connections")));
                    userData.put("maxFileSize", cursor.getInt(cursor.getColumnIndexOrThrow("max_file_size")));
                    userData.put("isActive", true);

                    String permsJson = cursor.getString(cursor.getColumnIndexOrThrow("permissions"));
                    List<String> perms = new ArrayList<>();
                    if (permsJson != null) {
                        try {
                            JSONArray arr = new JSONArray(permsJson);
                            for (int i = 0; i < arr.length(); i++) {
                                perms.add(arr.getString(i));
                            }
                        } catch (Exception ex) {
                            // ignore json parse error
                        }
                    }
                    userData.put("permissions", perms);

                    result.put("success", true);
                    result.put("user", userData);
                } else {
                    result.put("error", "Invalid password");
                }
                cursor.close();
            } else {
                result.put("error", "User not found");
            }
            if (cursor != null) cursor.close();
            db.close();
        } catch (Exception e) {
            result.put("error", "SQLite fallback error: " + e.getMessage());
        }
        return result;
    }
    
    private FtpUserModel createFtpUserFromMap(Map<String, Object> userData) {
        FtpUserModel user = new FtpUserModel();
        user.setId((String) userData.get("id"));
        user.setUsername((String) userData.get("username"));
        user.setEmail((String) userData.get("email"));
        user.setRole((String) userData.get("role"));
        user.setRootPath((String) userData.get("rootPath"));
        user.setMaxConnections((Integer) userData.get("maxConnections"));
        user.setMaxFileSize((Integer) userData.get("maxFileSize"));
        user.setActive((Boolean) userData.get("isActive"));
        
        // Set permissions
        @SuppressWarnings("unchecked")
        List<String> permissions = (List<String>) userData.get("permissions");
        if (permissions != null) {
            user.setPermissions(permissions);
        }
        
        return user;
    }
    
    private void updateUserRootPath(FtpUserModel currentUser) {
        if (currentUser != null && currentUser.getRootPath() != null) {
            clientHandler.setRootPath(currentUser.getRootPath());
            clientHandler.setCurrentDir(currentUser.getRootPath());
            clientHandler.getManager().addLog("Updated root path for user " + clientHandler.getCurrentUsername() + ": " + currentUser.getRootPath());
        }
    }
    
    private boolean isClientBlocked(String clientAddress, long currentTime) {
        Integer attempts = failedAttempts.get(clientAddress);
        Long lastAttempt = lastAttemptTime.get(clientAddress);
        
        if (attempts == null || lastAttempt == null) {
            return false;
        }
        
        // Reset attempts after 1 minute
        if (currentTime - lastAttempt > 60 * 1000) {
            failedAttempts.remove(clientAddress);
            lastAttemptTime.remove(clientAddress);
            return false;
        }
        
        // Block after 5 failed attempts
        return attempts >= 5;
    }
    
    public static void clearBlockedClients() {
        failedAttempts.clear();
        lastAttemptTime.clear();
    }
    
    private void recordFailedAttempt(String clientAddress, long currentTime) {
        Integer attempts = failedAttempts.getOrDefault(clientAddress, 0);
        failedAttempts.put(clientAddress, attempts + 1);
        lastAttemptTime.put(clientAddress, currentTime);
    }

    private int getCurrentUserConnections(String username) {
        int count = 0;
        synchronized (SimpleFtpServer.getClientsList()) {
            for (FtpClientConnectionHandler client : SimpleFtpServer.getClientsList()) {
                if (client.getCurrentUsername() != null && client.getCurrentUsername().equals(username)) {
                    count++;
                }
            }
        }
        return count;
    }

    /**
     * Force disconnect all sessions for a specific user
     * Used when admin changes password or wants to disconnect user
     */
    public static void forceDisconnectUser(String username) {
        synchronized (SimpleFtpServer.getClientsList()) {
            List<FtpClientConnectionHandler> clientsToDisconnect = new ArrayList<>();
            
            for (FtpClientConnectionHandler client : SimpleFtpServer.getClientsList()) {
                if (client.getCurrentUsername() != null && client.getCurrentUsername().equals(username)) {
                    clientsToDisconnect.add(client);
                }
            }
            
            // Disconnect all sessions for this user
            for (FtpClientConnectionHandler client : clientsToDisconnect) {
                try {
                    client.getManager().addLog("🔒 SECURITY: Force disconnecting user due to password change: " + username + " (" + client.getSocket().getInetAddress().getHostAddress() + ")");
                    client.sendResponse("421 Service not available - Account password changed");
                    client.close();
                } catch (Exception e) {
                    client.getManager().addLog("Error force disconnecting user " + username + ": " + e.getMessage());
                }
            }
            
            if (!clientsToDisconnect.isEmpty()) {
                // Log through any available client handler
                if (!clientsToDisconnect.isEmpty()) {
                    clientsToDisconnect.get(0).getManager().addLog("🔒 SECURITY: Force disconnected " + clientsToDisconnect.size() + " session(s) for user: " + username);
                }
            }
        }
    }

    /**
     * Force disconnect all sessions for a specific IP address
     * Used for security purposes
     */
    public static void forceDisconnectByIP(String ipAddress) {
        synchronized (SimpleFtpServer.getClientsList()) {
            List<FtpClientConnectionHandler> clientsToDisconnect = new ArrayList<>();
            
            for (FtpClientConnectionHandler client : SimpleFtpServer.getClientsList()) {
                if (client.getSocket().getInetAddress().getHostAddress().equals(ipAddress)) {
                    clientsToDisconnect.add(client);
                }
            }
            
            // Disconnect all sessions from this IP
            for (FtpClientConnectionHandler client : clientsToDisconnect) {
                try {
                    String username = client.getCurrentUsername() != null ? client.getCurrentUsername() : "anonymous";
                    client.getManager().addLog("🔒 SECURITY: Force disconnecting IP: " + ipAddress + " (User: " + username + ")");
                    client.sendResponse("421 Service not available - IP blocked");
                    client.close();
                } catch (Exception e) {
                    client.getManager().addLog("Error force disconnecting IP " + ipAddress + ": " + e.getMessage());
                }
            }
            
            if (!clientsToDisconnect.isEmpty()) {
                // Log through any available client handler
                if (!clientsToDisconnect.isEmpty()) {
                    clientsToDisconnect.get(0).getManager().addLog("🔒 SECURITY: Force disconnected " + clientsToDisconnect.size() + " session(s) from IP: " + ipAddress);
                }
            }
        }
    }

    /**
     * Get list of currently connected users with their details
     */
    public static List<Map<String, Object>> getConnectedUsers() {
        List<Map<String, Object>> connectedUsers = new ArrayList<>();
        
        synchronized (SimpleFtpServer.getClientsList()) {
            for (FtpClientConnectionHandler client : SimpleFtpServer.getClientsList()) {
                if (client.getCurrentUsername() != null) {
                    Map<String, Object> userInfo = new HashMap<>();
                    userInfo.put("username", client.getCurrentUsername());
                    userInfo.put("ipAddress", client.getSocket().getInetAddress().getHostAddress());
                    userInfo.put("connectedTime", System.currentTimeMillis());
                    userInfo.put("authenticated", client.isAuthenticated());
                    connectedUsers.add(userInfo);
                }
            }
        }
        
        return connectedUsers;
    }
}
