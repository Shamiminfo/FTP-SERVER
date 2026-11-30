package com.example.ftp_09_14_20225.handlers;

import java.io.*;
import java.net.*;
import java.util.*;
import java.text.SimpleDateFormat;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.TimeUnit;
import android.os.Handler;
import android.os.Looper;
import io.flutter.plugin.common.MethodChannel;
import com.example.ftp_09_14_20225.FtpServerManager;
import com.example.ftp_09_14_20225.SimpleFtpServer;
import com.example.ftp_09_14_20225.processors.FtpCommandProcessingEngine;
import com.example.ftp_09_14_20225.models.FtpUserModel;

/**
 * FTP Client Connection Handler
 * Manages individual client connections, authentication, and command processing
 * Separated from main server for better maintainability and scalability
 */
public class FtpClientConnectionHandler extends Thread {
    private static final String TAG = "FtpClientConnectionHandler";
    
    private Socket socket;
    private String rootPath;
    private FtpServerManager manager;
    private BufferedReader reader;
    private PrintWriter writer;
    private String currentDir;
    private boolean authenticated = false;
    private String externalIpAddress;
    private ServerSocket passiveSocket = null;
    private String serverUsername;
    private String serverPassword;
    private FtpUserModel currentUser = null;
    private String currentUsername = null;
    private FtpCommandProcessingEngine commandProcessor;
    private File renameTargetFile = null;

    public FtpClientConnectionHandler(Socket socket, String rootPath, FtpServerManager manager, 
                           String externalIpAddress, String serverUsername, String serverPassword) {
        this.socket = socket;
        this.rootPath = rootPath;
        this.manager = manager;
        this.currentDir = rootPath;
        this.externalIpAddress = externalIpAddress;
        this.serverUsername = serverUsername;
        this.serverPassword = serverPassword;
        this.commandProcessor = new FtpCommandProcessingEngine(this);
    }

    @Override
    public void run() {
        try {
            reader = new BufferedReader(new InputStreamReader(socket.getInputStream()));
            writer = new PrintWriter(socket.getOutputStream(), true);
            
            // Log client connection
            String clientAddress = socket.getInetAddress().getHostAddress();
            manager.addLog("Client connected from: " + clientAddress);
            
            manager.onClientConnected();
            sendResponse("220 Welcome to Simple FTP Server");

            String line;
            while ((line = reader.readLine()) != null) {
                if (!commandProcessor.processCommand(line)) {
                    break;
                }
            }
        } catch (IOException e) {
            manager.addLog("Client connection error: " + e.getMessage());
        } finally {
            manager.addLog("Client disconnected from: " + socket.getInetAddress().getHostAddress());
            close();
        }
    }

    public void close() {
        try {
            if (reader != null) reader.close();
            if (writer != null) writer.close();
            if (socket != null) socket.close();
            if (passiveSocket != null && !passiveSocket.isClosed()) {
                passiveSocket.close();
            }
        } catch (IOException e) {
            manager.addLog("Error closing client connection: " + e.getMessage());
        } finally {
            // Remove from clients list first
            synchronized (SimpleFtpServer.getClientsList()) {
                SimpleFtpServer.getClientsList().remove(this);
            }
            // Then notify manager about disconnection
            manager.onClientDisconnected();
        }
    }

    public void sendResponse(String response) {
        writer.println(response);
        manager.addLog("SENT: " + response);
    }

    // Getters and setters for command processor
    public String getCurrentDir() { return currentDir; }
    public void setCurrentDir(String currentDir) { this.currentDir = currentDir; }
    
    public boolean isAuthenticated() { return authenticated; }
    public void setAuthenticated(boolean authenticated) { this.authenticated = authenticated; }
    
    public String getCurrentUsername() { return currentUsername; }
    public void setCurrentUsername(String currentUsername) { this.currentUsername = currentUsername; }
    
    public FtpUserModel getCurrentUser() { return currentUser; }
    public void setCurrentUser(FtpUserModel currentUser) { this.currentUser = currentUser; }
    
    public String getRootPath() { return rootPath; }
    public void setRootPath(String rootPath) { this.rootPath = rootPath; }
    
    public ServerSocket getPassiveSocket() { return passiveSocket; }
    public void setPassiveSocket(ServerSocket passiveSocket) { this.passiveSocket = passiveSocket; }
    
    public String getExternalIpAddress() { return externalIpAddress; }
    public FtpServerManager getManager() { return manager; }
    public Socket getSocket() { return socket; }
    
    public File getRenameTargetFile() { return renameTargetFile; }
    public void setRenameTargetFile(File renameTargetFile) { this.renameTargetFile = renameTargetFile; }

    private boolean isSecureTls = false;
    private char dataProtectionLevel = 'C';

    public boolean isSecureTls() { return isSecureTls; }
    public char getDataProtectionLevel() { return dataProtectionLevel; }
    public void setDataProtectionLevel(char level) { this.dataProtectionLevel = level; }

    public void upgradeToTls() {
        try {
            android.content.Context ctx = manager != null ? manager.getContext() : null;
            javax.net.ssl.SSLSocketFactory ssf = com.example.ftp_09_14_20225.managers.FtpSslHelper.getSocketFactory(ctx);
            if (ssf != null) {
                javax.net.ssl.SSLSocket sslSocket = (javax.net.ssl.SSLSocket) ssf.createSocket(
                    socket,
                    socket.getInetAddress().getHostAddress(),
                    socket.getPort(),
                    true
                );
                sslSocket.setUseClientMode(false);
                sslSocket.startHandshake();

                this.socket = sslSocket;
                this.reader = new BufferedReader(new InputStreamReader(sslSocket.getInputStream()));
                this.writer = new PrintWriter(sslSocket.getOutputStream(), true);
                this.isSecureTls = true;
                manager.addLog("Connection upgraded to FTPS (TLS)");
            } else {
                manager.addLog("Cannot upgrade to TLS: SSLSocketFactory unavailable");
            }
        } catch (Exception e) {
            manager.addLog("TLS Handshake error: " + e.getMessage());
        }
    }

    public Socket wrapDataSocket(Socket rawSocket) {
        if (isSecureTls && dataProtectionLevel == 'P') {
            try {
                android.content.Context ctx = manager != null ? manager.getContext() : null;
                javax.net.ssl.SSLSocketFactory ssf = com.example.ftp_09_14_20225.managers.FtpSslHelper.getSocketFactory(ctx);
                if (ssf != null) {
                    javax.net.ssl.SSLSocket sslData = (javax.net.ssl.SSLSocket) ssf.createSocket(
                        rawSocket,
                        rawSocket.getInetAddress().getHostAddress(),
                        rawSocket.getPort(),
                        true
                    );
                    sslData.setUseClientMode(false);
                    return sslData;
                } else {
                    manager.addLog("Error: SSLSocketFactory unavailable for PROT P data socket");
                    return null; // Disallow plaintext fallback
                }
            } catch (Exception e) {
                manager.addLog("Error wrapping data socket in TLS: " + e.getMessage());
                return null; // Disallow plaintext fallback
            }
        }
        return rawSocket;
    }
}
