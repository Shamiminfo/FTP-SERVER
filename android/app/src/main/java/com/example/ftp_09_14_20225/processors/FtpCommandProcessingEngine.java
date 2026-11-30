package com.example.ftp_09_14_20225.processors;

import java.io.*;
import java.net.*;
import java.util.*;
import java.text.SimpleDateFormat;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.TimeUnit;
import android.os.Handler;
import android.os.Looper;
import io.flutter.plugin.common.MethodChannel;
import com.example.ftp_09_14_20225.handlers.FtpClientConnectionHandler;
import com.example.ftp_09_14_20225.managers.FtpFileOperationsManager;
import com.example.ftp_09_14_20225.managers.FtpUserAuthenticationService;
import com.example.ftp_09_14_20225.managers.FtpUserPermissionControlSystem;
import com.example.ftp_09_14_20225.models.FtpUserModel;

/**
 * FTP Command Processing Engine
 * Handles all FTP protocol commands and routes them to appropriate managers
 * Separated for better maintainability and modular design
 */
public class FtpCommandProcessingEngine {
    private static final String TAG = "FtpCommandProcessingEngine";
    
    private FtpClientConnectionHandler clientHandler;
    private FtpFileOperationsManager fileManager;
    private FtpUserAuthenticationService authManager;
    private FtpUserPermissionControlSystem permissionManager;
    
    // Static maps for failed attempts tracking
    private static Map<String, Integer> failedAttempts = new HashMap<>();
    private static Map<String, Long> lastAttemptTime = new HashMap<>();

    public FtpCommandProcessingEngine(FtpClientConnectionHandler clientHandler) {
        this.clientHandler = clientHandler;
        this.fileManager = new FtpFileOperationsManager(clientHandler);
        this.authManager = new FtpUserAuthenticationService(clientHandler);
        this.permissionManager = new FtpUserPermissionControlSystem(clientHandler);
    }

    public boolean processCommand(String command) {
        String[] parts = command.trim().split("\\s+");
        String cmd = parts[0].toUpperCase();
        
        // Log the command for debugging
        clientHandler.getManager().addLog("RECEIVED: " + command);

        switch (cmd) {
            case "USER":
                authManager.handleUser(parts);
                break;
            case "PASS":
                authManager.handlePass(parts);
                break;
            case "PWD":
                fileManager.handlePwd();
                break;
            case "LIST":
                fileManager.handleList();
                break;
            case "MLSD":
                fileManager.handleMlsd();
                break;
            case "NLST":
                fileManager.handleNlst();
                break;
            case "CWD":
                fileManager.handleCwd(parts);
                break;
            case "RETR":
                fileManager.handleRetr(parts);
                break;
            case "STOR":
                fileManager.handleStor(parts);
                break;
            case "QUIT":
                clientHandler.sendResponse("221 Goodbye");
                return false;
            case "SYST":
                clientHandler.sendResponse("215 UNIX Type: L8");
                break;
            case "TYPE":
                clientHandler.sendResponse("200 Type set to " + (parts.length > 1 ? parts[1] : "A"));
                break;
            case "PASV":
                fileManager.handlePasv();
                break;
            case "PORT":
                fileManager.handlePort(parts);
                break;
            case "CDUP":
                fileManager.handleCdup();
                break;
            case "MKD":
                fileManager.handleMkd(parts);
                break;
            case "RMD":
                fileManager.handleRmd(parts);
                break;
            case "DELE":
                fileManager.handleDele(parts);
                break;
            case "RNFR":
                fileManager.handleRnfr(parts);
                break;
            case "RNTO":
                fileManager.handleRnto(parts);
                break;
            case "SIZE":
                fileManager.handleSize(parts);
                break;
            case "MDTM":
                fileManager.handleMdtm(parts);
                break;
            case "AUTH":
                if (parts.length > 1 && (parts[1].equalsIgnoreCase("TLS") || parts[1].equalsIgnoreCase("SSL"))) {
                    clientHandler.sendResponse("234 Enabling TLS Connection");
                    clientHandler.upgradeToTls();
                } else {
                    clientHandler.sendResponse("504 Unknown authentication mechanism");
                }
                break;
            case "PBSZ":
                clientHandler.sendResponse("200 PBSZ 0 successful");
                break;
            case "PROT":
                if (parts.length > 1 && parts[1].equalsIgnoreCase("P")) {
                    clientHandler.setDataProtectionLevel('P');
                    clientHandler.sendResponse("200 Protection level set to P");
                } else if (parts.length > 1 && parts[1].equalsIgnoreCase("C")) {
                    clientHandler.setDataProtectionLevel('C');
                    clientHandler.sendResponse("200 Protection level set to C");
                } else {
                    clientHandler.sendResponse("504 Protection level not supported");
                }
                break;
            case "FEAT":
                clientHandler.sendResponse("211-Features:");
                clientHandler.sendResponse(" AUTH TLS");
                clientHandler.sendResponse(" AUTH SSL");
                clientHandler.sendResponse(" PBSZ");
                clientHandler.sendResponse(" PROT");
                clientHandler.sendResponse(" PASV");
                clientHandler.sendResponse(" SIZE");
                clientHandler.sendResponse(" MDTM");
                clientHandler.sendResponse(" MLSD");
                clientHandler.sendResponse(" UTF8");
                clientHandler.sendResponse("211 End");
                break;
            case "OPTS":
                clientHandler.sendResponse("200 OPTS command successful");
                break;
            case "NOOP":
                clientHandler.sendResponse("200 NOOP command successful");
                break;
            default:
                clientHandler.getManager().addLog("Unimplemented command: " + cmd);
                clientHandler.sendResponse("502 Command not implemented");
                break;
        }
        return true;
    }
}
