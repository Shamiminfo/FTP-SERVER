# FTP Server

[![License](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](LICENSE)

An open-source Flutter-based **FTP / FTPS** and **HTTP / HTTPS** file-sharing server for Android, enabling fast local Wi-Fi file transfers with multi-user Role-Based Access Control (RBAC), SQLite activity logging, QR code connection sharing, and **English / Bangla (`en` / `bn`)** localization.

**Original Author:** Md. Shamim Hossen  
**Copyright:** © 2026 Md. Shamim Hossen  
**License:** [Apache License 2.0](LICENSE) (`SPDX: Apache-2.0`)

---

## Feature Overview

- **Native Android FTP & FTPS Server:** Multi-threaded Java FTP engine (`SimpleFtpServer`, `FtpServerManager`) supporting passive mode data sockets, foreground service persistence (`FtpForegroundService`), and TLS/SSL (`FtpSslHelper`).
- **Built-in HTTP / HTTPS Web File Manager:** Dart `dart:io` `HttpServer` (`WebServerService`) serving a browser-based file manager with upload, download, folder creation, rename, text preview/edit, session management, and file locking.
- **Multi-User & Role-Based Access Control (RBAC):** SQLite-backed user and custom role management with per-user root paths, connection limits, and max file size limits.
- **Activity Logging:** Tracks `FTP`, `FTPS`, `HTTP`, and `HTTPS` events (`success`, `failed`, `denied`) with client IP and timestamp.
- **QR Code Connection Sharing:** Generates scannable QR codes (`qr_flutter`) for quick client connection.
- **Bilingual UI & Material 3 Themes:** English (`en`) and Bangla (`bn`) localization with Light, Dark, and System themes.

---

## Screenshots

> Screenshots will be added from verified Android builds in a future documentation update.

---

## Architecture Overview

FTP Server uses a **hybrid Flutter + Native Android** architecture:
- **Flutter UI & State (`lib/`):** Feature modules (`home`, `settings`, `user_management`, `activity_log`) powered by `flutter_bloc`, `provider`, and ViewModels.
- **Platform Channels:** `ftp_server_channel` (`FtpService`) and `ftp_auth_channel` (`SecurityService`) bridge Dart to the native Android Java engine.
- **Native FTP/FTPS Engine (`android/app/src/main/java/.../`):** Handles TCP control/data sockets, FTP commands, TLS wrapping, and Android foreground service execution.
- **Web File Manager (`WebServerService`):** Runs an in-process `dart:io` `HttpServer` for browser-based transfers and cross-platform fallback.
- **SQLite (`ftp_server.db`, v3):** Stores `roles`, `users`, `activity_logs`, and `app_settings`.

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and [docs/DATABASE.md](docs/DATABASE.md) for full details.

---

## How FTP / FTPS and HTTP / HTTPS Work

- **FTP / FTPS (`port 2121` default):** Connect from any standard FTP client (FileZilla, WinSCP, macOS Finder, Windows Explorer) on the same Wi-Fi network. FTPS uses TLS/SSL via `FtpSslHelper` when a PKCS#12 keystore (`assets/certificates/server.p12`) and runtime keystore password are configured.
- **HTTP / HTTPS (`port 8080` default):** Start the Web Server to access files from any web browser without installing an FTP client.

---

## Installation & Development Setup

### Prerequisites
- Flutter SDK `>= 3.47.5` (Dart `sdk: ^3.9.0`)
- Android Studio / Android SDK with Java 11
- OpenSSL (optional, for generating local self-signed TLS/FTPS development certificates)

### Quick Start

```bash
# 1. Install dependencies
flutter pub get

# 2. Generate localization files
flutter gen-l10n

# 3. Run static analysis
flutter analyze

# 4. Run unit tests
flutter test

# 5. Run on a connected Android device or emulator
flutter run
```

See [docs/INSTALLATION.md](docs/INSTALLATION.md) and [docs/CONFIGURATION.md](docs/CONFIGURATION.md) for detailed instructions.

---

## Security Considerations

- **Trusted Local Networks:** Designed for local Wi-Fi networks; avoid exposing plain FTP/HTTP on untrusted public networks.
- **Prefer Encrypted Modes:** Use FTPS or HTTPS when transferring sensitive files over shared Wi-Fi.
- **No Committed Secrets:** Private keys, `.env` files, and keystores are excluded by `.gitignore`.
- **Vulnerability Reporting:** See [SECURITY.md](SECURITY.md) for responsible disclosure guidelines.

---

## Testing

```bash
# Format check
dart format --output=none --set-exit-if-changed lib test

# Static analysis
flutter analyze

# Unit tests
flutter test

# Debug APK build
flutter build apk --debug
```

All 15 unit and widget tests pass on the Dart VM (`flutter test`). Physical Android device FTP/FTPS transfer testing is pending.

---

## Contributing

Contributions are welcome under the **Apache License 2.0**! Please read [CONTRIBUTING.md](CONTRIBUTING.md) and [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) before opening a Pull Request.

---

## Roadmap

- First-run admin password setup onboarding (replacing default credentials)
- Runtime per-install TLS certificate generation for FTPS/HTTPS
- Expanded widget, BLoC, and integration test coverage
- Signed Android release APK distribution

---

## Documentation

- [Architecture Overview](docs/ARCHITECTURE.md)
- [Installation Guide](docs/INSTALLATION.md)
- [Configuration Guide](docs/CONFIGURATION.md)
- [Database Schema](docs/DATABASE.md)
- [Development Guide](docs/DEVELOPMENT.md)
- [Troubleshooting](docs/TROUBLESHOOTING.md)
- [Release Guide](docs/RELEASE_GUIDE.md)

---

## License & Copyright

Copyright 2026 Md. Shamim Hossen

Licensed under the **Apache License, Version 2.0** (the "License"); you may not use this file except in compliance with the License. You may obtain a copy of the License at <https://www.apache.org/licenses/LICENSE-2.0>.

Under Apache License 2.0, you are free to use (including for commercial and non-commercial purposes), modify, fork, redistribute, and build upon this software in accordance with the terms of the [LICENSE](LICENSE) and [NOTICE](NOTICE) files.

---

## Acknowledgements

- Built with [Flutter](https://flutter.dev/) and [Dart](https://dart.dev/).
- Fonts: `Roboto` and `Noto Sans Bengali` via Google Fonts.
- All open-source package authors listed in [pubspec.yaml](pubspec.yaml).
