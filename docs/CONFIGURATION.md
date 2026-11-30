# Configuration Guide

## 1. Application Constants

Core defaults are defined in `lib/core/constants/app_constants.dart`:

| Constant | Default Value | Description |
| :--- | :--- | :--- |
| `appName` | `'Local FTP Server'` | Display name of the application |
| `appVersion` | `'1.0.0'` | Application version string |
| `defaultPort` | `2121` | Default FTP server port (non-privileged) |
| `defaultSharePath` | `'/storage/emulated/0/Download'` | Default Android shared directory |
| `connectionTimeout` | `30000` (ms) | Socket connection timeout |
| `readTimeout` | `60000` (ms) | Socket read timeout |
| `supportedLanguages` | `['en', 'bn']` | Supported locales |

> **Security Note:** `AppConstants` also contains `defaultUsername` (`ftpuser`) and `defaultPassword` (`ftppass`). Change default credentials immediately in production or before exposing the server on any shared network.

---

## 2. Environment Variables (`.env.example`)

Copy `.env.example` to `.env` for local reference. `.env` is ignored by `.gitignore` and must never be committed.

---

## 3. Local TLS / FTPS Certificates

The app supports:
- **HTTPS** via `WebServerService` (`assets/certificates/server.crt` and `assets/certificates/server.key`)
- **FTPS** via `FtpSslHelper.java` (`assets/certificates/server.p12`)

To generate a self-signed certificate pair and PKCS#12 keystore for local development using OpenSSL:

```bash
mkdir -p assets/certificates

# Generate self-signed cert & private key
openssl req -x509 -newkey rsa:2048 -keyout assets/certificates/server.key \
  -out assets/certificates/server.crt -days 365 -nodes \
  -subj "/CN=localhost"

# Export to PKCS#12 keystore for Android FTPS
openssl pkcs12 -export -in assets/certificates/server.crt \
  -inkey assets/certificates/server.key \
  -out assets/certificates/server.p12 -name ftpserver
```

> **Important:** `assets/certificates/*.key`, `*.crt`, `*.p12`, and `*.pem` are excluded by `.gitignore` so private keys are never committed to version control.

---

## 4. Android Permissions (`AndroidManifest.xml`)

The Android build declares:
- **Storage:** `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE` (`maxSdkVersion="28"`), `MANAGE_EXTERNAL_STORAGE`
- **Network:** `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`
- **Foreground Service & Power:** `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_DATA_SYNC`, `WAKE_LOCK`, `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`
- **Notifications:** `POST_NOTIFICATIONS`, `VIBRATE`, `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`
- **Cleartext Traffic:** `android:usesCleartextTraffic="true"` (needed for local plain HTTP/FTP on Wi-Fi)

---

## 5. Android Application ID & Release Signing

Before publishing to Google Play or distributing APKs:
1. Update `namespace` and `applicationId` in `android/app/build.gradle.kts` from `com.example.ftp_09_14_20225` to your own reverse-domain identifier.
2. Replace `signingConfigs.getByName("debug")` in `buildTypes.release` with a proper release signing config backed by `android/key.properties` (excluded by `.gitignore`).
