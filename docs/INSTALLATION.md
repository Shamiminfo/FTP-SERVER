# Installation Guide

## Prerequisites

- **Flutter SDK:** `>= 3.47.5` (Dart `sdk: ^3.9.0` required in `pubspec.yaml`)
- **Android Toolchain:**
  - Android Studio / Android SDK
  - Java 11 (required by `android/app/build.gradle.kts` with `coreLibraryDesugaringEnabled = true`)
- **Git** for version control
- **OpenSSL** (optional, for generating local self-signed TLS/FTPS certificates)

Verify your Flutter installation:

```bash
flutter doctor -v
```

---

## Setup Steps

### 1. Clone the Repository

```bash
git clone <repository-url>
cd ftp_09_14_20225
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Generate Localization Files

Localization files are generated from `lib/l10n/app_en.arb` and `lib/l10n/app_bn.arb` per `l10n.yaml`:

```bash
flutter gen-l10n
```

### 4. Generate Local TLS/FTPS Certificates (Optional for HTTPS/FTPS)

Private keys and keystores are excluded from Git via `.gitignore`. If you want to test HTTPS or FTPS locally, generate self-signed development certificates in `assets/certificates/` following [docs/CONFIGURATION.md](CONFIGURATION.md).

### 5. Run the Application

Connect an Android device (with USB debugging enabled) or start an Android emulator:

```bash
flutter run
```

---

## Building for Android

```bash
# Debug APK
flutter build apk --debug

# Release APK (requires configuring release signing in android/app/build.gradle.kts)
flutter build apk --release
```
