# Architecture Overview

## 1. High-Level System Architecture

Local FTP Server uses a **hybrid Flutter + Native Android** architecture:

```
+-------------------------------------------------------------------+
|                        Flutter UI Layer                           |
|  Features: home, settings, user_management, activity_log          |
|  Localization: en, bn (ARB -> AppLocalizations)                   |
+-------------------------------------------------------------------+
         |                                      |
         v                                      v
+-------------------------+        +--------------------------------+
|   State Management      |        |        Core Services           |
| - BLoC (User, Server,   |        | - UserManagementService        |
|   Settings)             |        | - AuthenticationService        |
| - ViewModels            |        | - CustomRoleServiceSQLite      |
| - Legacy Providers      |        | - ActivityLogService           |
+-------------------------+        | - SessionManagerService        |
                                   | - FileLockService              |
                                   | - PasswordSecurityService      |
                                   +--------------------------------+
         |                                      |
         | MethodChannel                        | dart:io HttpServer
         v                                      v
+----------------------------------+   +----------------------------+
| Native Android FTP/FTPS Engine   |   |  WebServerService (Dart)   |
| - FtpServerManager.java          |   |  - HTTP / HTTPS            |
| - SimpleFtpServer.java           |   |  - Embedded Web UI         |
| - FtpCommandProcessingEngine     |   |  - Session + File Locks    |
| - FtpFileOperationsManager       |   +----------------------------+
| - FtpSslHelper.java (FTPS)       |
| - FtpForegroundService.java      |
+----------------------------------+
         |
         v
+----------------------------------+
| SQLite (ftp_server.db, v3)       |
| - roles, users, activity_logs,   |
|   app_settings                   |
+----------------------------------+
```

---

## 2. Directory Structure

```
lib/
├── main.dart                     # App entry point, service init, MultiProvider & routing
├── core/
│   ├── bloc/                     # BLoCs, events, and states (user, server, settings)
│   ├── constants/                # AppConstants (ports, timeouts, storage keys)
│   ├── database/                 # DatabaseHelper (SQLite v3 schema & migrations)
│   ├── localization/             # Localization helpers
│   ├── models/                   # ActivityLogModel, FtpSettingsModel, UserModel
│   ├── providers/                # ThemeProvider, LanguageProvider, ServerProvider
│   ├── services/                 # Business logic, MethodChannel bridges, WebServerService
│   ├── theme/                    # AppTheme, AppColors (Material 3 light/dark)
│   ├── utils/                    # Shared utility helpers
│   └── viewmodels/               # BaseViewModel, ServerViewModel, SettingsViewModel, UserManagementViewModel
├── features/
│   ├── activity_log/             # Activity log screen
│   ├── home/                     # Home screen, QR modal sheet, widgets
│   ├── settings/                 # Settings & FTP settings screens
│   └── user_management/          # Users, roles, validators, SQLite role service
├── generated/l10n/               # Generated AppLocalizations classes
├── l10n/                         # app_en.arb, app_bn.arb
└── shared/widgets/               # Reusable UI components (status card, QR card, nav bar)

android/app/src/main/java/com/example/ftp_09_14_20225/
├── MainActivity.java             # FlutterActivity + MethodChannel registration
├── FtpServerManager.java         # Lifecycle & log management for FTP server
├── SimpleFtpServer.java          # Socket server loop & client dispatch
├── handlers/                     # FtpClientConnectionHandler.java
├── managers/                     # File ops, SSL/TLS, auth, permissions
├── processors/                   # FtpCommandProcessingEngine.java
├── models/                       # FtpServerModel, FtpServerStatus, FtpUserModel
├── repository/                   # FtpServerRepository.java
├── services/                     # FtpForegroundService.java
└── viewmodel/                    # FtpServerViewModel.java
```

---

## 3. Platform Channels

- **`ftp_server_channel`** (`FtpService`, `WebServerService`): Starts/stops the native FTP/FTPS server and queries server status.
- **`ftp_auth_channel`** (`SecurityService`): Updates live user configuration, force-disconnects users or IPs, and retrieves active connected users.

---

## 4. Architectural Notes & Technical Debt

- **Dual State Management:** `lib/main.dart` registers both legacy `ChangeNotifierProvider`s (`ThemeProvider`, `LanguageProvider`, `ServerProvider`) and `BlocProvider` + ViewModel wrappers. Consolidating onto BLoC or ViewModels over time will reduce indirection.
- **WebServerService Size:** `lib/core/services/web_server_service.dart` is 2,817 lines and embeds the HTML/CSS/JS web file-manager UI as Dart string literals. Splitting HTTP routing, auth/session middleware, and static HTML templates into separate files is recommended for long-term maintainability.
