# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Official **Apache License 2.0** (`LICENSE`) and third-party `NOTICE` attributing **Md. Shamim Hossen** (`Copyright 2026 Md. Shamim Hossen`).
- Non-bypassable first-run administrator setup screen (`InitialAdminSetupScreen`) with English and Bangla localization.
- `android/key.properties.example` template for external Android release signing.
- Public documentation suite under `docs/` (`ARCHITECTURE.md`, `INSTALLATION.md`, `CONFIGURATION.md`, `DATABASE.md`, `DEVELOPMENT.md`, `TROUBLESHOOTING.md`, `RELEASE_GUIDE.md`).
- Community and governance files (`CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `SECURITY.md`, `SUPPORT.md`).
- GitHub Issue templates, Pull Request template, Dependabot configuration (`.github/dependabot.yml`), and GitHub Actions CI workflow (`.github/workflows/ci.yml`).
- `.editorconfig`, `.gitattributes`, `.env.example`, and hardened `.gitignore` (excluding private keys, keystores, and `.env` files).
- Explicit `uuid: ^4.5.1` dependency in `pubspec.yaml`.

### Changed
- Updated project identity to **FTP Server** (`AndroidManifest.xml`, `Info.plist`, Windows/Linux/Web targets, `app_en.arb`, `AppConstants`, `pubspec.yaml`, `README.md`).
- Upgraded password hashing to **PBKDF2-HMAC-SHA256** (`100,000` iterations) in `PasswordSecurityService` and `FtpUserAuthenticationService.java` with transparent login migration.
- Removed debug signing fallback from Android `release` builds in `android/app/build.gradle.kts`.
- Removed hardcoded `KEYSTORE_PASS` from `FtpSslHelper.java` in favor of runtime lookup.
- Formatted all Dart files under `lib/` and `test/` with `dart format` and cleaned up safe analyzer lints.

### Removed
- Removed automatic `admin / admin123` default account creation and hardcoded default credential UI/constants.
- Removed unused `AppConstants.defaultUsername` and `AppConstants.defaultPassword`.
- Removed temporary `analyze_output.txt`, empty directories (`lib/data`, `lib/services`), and duplicate `lib/core/models/custom_role_model.dart`.

---

## [1.0.0+1] - Pre-release Baseline
- Initial codebase by Md. Shamim Hossen featuring Android native FTP/FTPS server, Dart `HttpServer` web file manager, SQLite RBAC user/role management, activity logging, QR code sharing, and English/Bangla (`en`/`bn`) localization.
