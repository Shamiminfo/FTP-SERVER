package com.example.ftp_09_14_20225;

import java.io.*;
import java.net.*;
import java.util.*;
import io.flutter.plugin.common.MethodChannel;
import com.example.ftp_09_14_20225.handlers.FtpClientConnectionHandler;

/**
 * Main FTP Server class - refactored for better maintainability
 * Now uses separate handler and manager classes
 */
public class SimpleFtpServer {
    private static final String TAG = "SimpleFtpServer";
    
    private String ipAddress;
    private int port;
    private String rootPath;
    private FtpServerManager manager;
    private String externalIpAddress;
    private ServerSocket serverSocket;
    private boolean running = false;
    private static final List<FtpClientConnectionHandler> clients = Collections.synchronizedList(new ArrayList<>());
    private String serverUsername;
    private String serverPassword;
    private int maxConnections = 10;
    private static boolean enableFiltering = false; // Default: show all files (filtering OFF)
    private static MethodChannel authChannel;

    public SimpleFtpServer(String ipAddress, int port, String rootPath, FtpServerManager manager, String username, String password) {
        this.ipAddress = ipAddress;
        this.port = port;
        this.rootPath = rootPath;
        this.manager = manager;
        this.externalIpAddress = ipAddress; // Use the same IP for external access
        // Remove hardcoded credentials - use dynamic authentication only
        this.serverUsername = null; // Will be set during authentication
        this.serverPassword = null; // Will be set during authentication
    }

    public static void setAuthChannel(MethodChannel channel) {
        authChannel = channel;
    }
    
    public void setFilteringEnabled(boolean enabled) {
        enableFiltering = enabled;
        manager.addLog("File filtering " + (enabled ? "enabled" : "disabled"));
    }
    
    public static boolean isFilteringEnabled() {
        return enableFiltering;
    }
    
    public static int getActiveClientsCount() {
        synchronized (clients) {
            return clients.size();
        }
    }
    
    public static List<FtpClientConnectionHandler> getClientsList() {
        return clients;
    }
    
    public static void updateLiveUserConfig(String username, List<String> permissions, String rootPath, int maxConnections, int maxFileSize) {
        synchronized (clients) {
            for (FtpClientConnectionHandler client : clients) {
                if (username.equals(client.getCurrentUsername()) && client.getCurrentUser() != null) {
                    client.getCurrentUser().setPermissions(permissions);
                    client.getCurrentUser().setRootPath(rootPath);
                    client.getCurrentUser().setMaxConnections(maxConnections);
                    client.getCurrentUser().setMaxFileSize(maxFileSize);
                    client.getManager().addLog("Live config updated for active user: " + username);
                }
            }
        }
    }
    
    public static MethodChannel getAuthChannel() {
        return authChannel;
    }

    public void start() throws IOException {
        int[] portsToTry = {port, 2122, 2123, 2124, 2125, 21, 22, 23, 24, 25};
        IOException lastException = null;
        
        for (int tryPort : portsToTry) {
            try {
                // Bind to all interfaces (0.0.0.0) to accept external connections
                serverSocket = new ServerSocket(tryPort, 10);
                this.port = tryPort; // Update port to actual bound port
                running = true;
                
                // Get the actual local address the server is bound to
                String actualAddress = serverSocket.getInetAddress().getHostAddress();
                if (actualAddress.equals("0.0.0.0")) {
                    actualAddress = ipAddress; // Use the provided IP for external access
                }
                manager.addLog("FTP Server listening on " + actualAddress + ":" + tryPort + " (all interfaces)");
                
                // Start accepting connections in a separate thread
                Thread acceptThread = new Thread(this::startAcceptingConnections);
                acceptThread.setDaemon(true);
                acceptThread.start();
                
                return; // Success, exit the method
                
            } catch (IOException e) {
                lastException = e;
                manager.addLog("Port " + tryPort + " not available: " + e.getMessage());
                if (serverSocket != null && !serverSocket.isClosed()) {
                    try {
                        serverSocket.close();
                    } catch (IOException closeException) {
                        // Ignore close exception
                    }
                    serverSocket = null;
                }
            }
        }
        
        // If we get here, all ports failed
        manager.addLog("Failed to start FTP server on any port. Last error: " + lastException.getMessage());
        running = false;
        throw lastException;
    }
    
    private void startAcceptingConnections() {
        // Accept connections in a loop
        while (running) {
            try {
                Socket clientSocket = serverSocket.accept();
                
                FtpClientConnectionHandler client;
                int currentTotal;
                synchronized (clients) {
                    if (clients.size() >= maxConnections) {
                        manager.addLog("Connection rejected - max connections reached: " + maxConnections);
                        clientSocket.close();
                        continue;
                    }
                    client = new FtpClientConnectionHandler(clientSocket, rootPath, manager, externalIpAddress, serverUsername, serverPassword);
                    clients.add(client);
                    currentTotal = clients.size();
                }
                client.start();
                
                manager.addLog("Client connected. Total connections: " + currentTotal + "/" + maxConnections);
            } catch (IOException e) {
                if (running) {
                    manager.addLog("Error accepting connection: " + e.getMessage());
                }
            }
        }
    }

    public void stop() {
        running = false;
        try {
            if (serverSocket != null && !serverSocket.isClosed()) {
                serverSocket.close();
                serverSocket = null;
            }
        } catch (IOException e) {
            manager.addLog("Error closing server socket: " + e.getMessage());
        }

        // Close all client connections safely to avoid ConcurrentModificationException
        List<FtpClientConnectionHandler> clientsCopy;
        synchronized(clients) {
            clientsCopy = new ArrayList<>(clients);
        }
        for (FtpClientConnectionHandler client : clientsCopy) {
            client.close();
        }
        synchronized(clients) {
            clients.clear();
        }
        
        // Clear brute force block list when server stops
        com.example.ftp_09_14_20225.managers.FtpUserAuthenticationService.clearBlockedClients();
        
        manager.addLog("FTP Server stopped");
    }
}
