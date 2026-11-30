package com.example.ftp_09_14_20225.managers;

import android.content.Context;
import java.io.InputStream;
import java.security.KeyStore;
import javax.net.ssl.KeyManagerFactory;
import javax.net.ssl.SSLContext;
import javax.net.ssl.SSLServerSocketFactory;
import javax.net.ssl.SSLSocketFactory;

/**
 * SSL/TLS Helper for FTPS (FTP over TLS/SSL) support
 */
public class FtpSslHelper {
    private static final String TAG = "FtpSslHelper";
    private static SSLContext sslContext = null;

    private static String resolveKeystorePassword(Context context) {
        String propPass = System.getProperty("ftp.keystore.password", "");
        if (propPass != null && !propPass.isEmpty()) {
            return propPass;
        }
        if (context != null) {
            android.content.SharedPreferences prefs = context.getSharedPreferences(
                    "FlutterSharedPreferences", Context.MODE_PRIVATE);
            String prefPass = prefs.getString("flutter.ftps_keystore_password", "");
            if (prefPass != null && !prefPass.isEmpty()) {
                return prefPass;
            }
        }
        return "";
    }

    public static synchronized SSLContext getSSLContext(Context context) {
        if (sslContext != null) {
            return sslContext;
        }

        try {
            String keystorePassword = resolveKeystorePassword(context);
            KeyStore keyStore = KeyStore.getInstance("PKCS12");
            InputStream is = null;

            if (context != null) {
                try {
                    // Try to load certificate from Flutter assets
                    is = context.getAssets().open("flutter_assets/assets/certificates/server.p12");
                } catch (Exception e1) {
                    try {
                        is = context.getAssets().open("assets/certificates/server.p12");
                    } catch (Exception e2) {
                        is = null;
                    }
                }
            }

            if (is != null && !keystorePassword.isEmpty()) {
                keyStore.load(is, keystorePassword.toCharArray());
                is.close();
            } else {
                if (is != null) {
                    is.close();
                }
                // Initialize empty keystore if file or password not configured
                keyStore.load(null, null);
            }

            KeyManagerFactory kmf = KeyManagerFactory.getInstance(KeyManagerFactory.getDefaultAlgorithm());
            kmf.init(keyStore, keystorePassword.isEmpty() ? null : keystorePassword.toCharArray());

            sslContext = SSLContext.getInstance("TLS");
            sslContext.init(kmf.getKeyManagers(), null, null);
            return sslContext;
        } catch (Exception e) {
            android.util.Log.e(TAG, "Failed to initialize SSLContext for FTPS: " + e.getMessage());
            try {
                sslContext = SSLContext.getDefault();
                return sslContext;
            } catch (Exception ex) {
                return null;
            }
        }
    }

    public static SSLSocketFactory getSocketFactory(Context context) {
        SSLContext sc = getSSLContext(context);
        return sc != null ? sc.getSocketFactory() : null;
    }

    public static SSLServerSocketFactory getServerSocketFactory(Context context) {
        SSLContext sc = getSSLContext(context);
        return sc != null ? sc.getServerSocketFactory() : null;
    }
}
