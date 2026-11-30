# Troubleshooting

## 1. HTTPS / FTPS Fails to Start (Missing Certificates)

**Symptom:** `WebServerService` logs `SSL Certificate or Private Key not found` or `FtpSslHelper` falls back to default SSLContext.  
**Cause:** Local TLS certificates are excluded from Git by `.gitignore` and must be generated locally.  
**Solution:** Generate `server.crt`, `server.key`, and `server.p12` in `assets/certificates/` using OpenSSL as described in [docs/CONFIGURATION.md](CONFIGURATION.md).

---

## 2. `sqflite` / `shared_preferences` Warnings During `flutter test`

**Symptom:** Running `flutter test` prints `Bad state: databaseFactory not initialized` or `MissingPluginException` during `web_server_test.dart`.  
**Cause:** Unit tests run in the Dart VM without Android/iOS platform channels or `sqflite_common_ffi` initialized. `WebServerService` catches these initialization errors and proceeds.  
**Status:** Known test environment limitation; all 12 unit tests still pass.

---

## 3. Cannot Connect to FTP/HTTP Server from Another Device

1. Ensure both devices are connected to the **same Wi-Fi network** (not guest/AP-isolated Wi-Fi).
2. Verify the port (`2121` for FTP, `8080` for HTTP) is not blocked by a firewall on the client machine.
3. On Android, ensure storage and notification permissions are granted and battery optimization is exempted if running in the background.

---

## 4. `flutter gen-l10n` / Missing Localization Symbols

If `AppLocalizations` is missing newly added keys, run:

```bash
flutter gen-l10n
```
