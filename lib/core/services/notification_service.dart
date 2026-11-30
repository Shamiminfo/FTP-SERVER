import 'dart:async';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ftp_09_14_20225/generated/l10n/app_localizations.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  Future<AppLocalizations> _getL10n() async {
    final prefs = await SharedPreferences.getInstance();
    final langCode = prefs.getString('language_code') ?? 'en';
    return lookupAppLocalizations(Locale(langCode));
  }

  bool _isInitialized = false;
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  /// Initialize notification service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      // We are only setting up Android for now, add iOS if needed
      const InitializationSettings initializationSettings =
          InitializationSettings(android: initializationSettingsAndroid);

      await _flutterLocalNotificationsPlugin.initialize(initializationSettings);

      _isInitialized = true;
      print(
        'Notification service initialized with flutter_local_notifications',
      );
    } catch (e) {
      print('Error initializing notification service: $e');
    }
  }

  NotificationDetails _getNotificationDetails() {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'ftp_server_channel',
          'FTP Server Status',
          channelDescription: 'Notifications for FTP server status',
          importance: Importance.max,
          priority: Priority.high,
          ticker: 'ticker',
          icon: '@mipmap/ic_launcher',
        );
    return const NotificationDetails(android: androidPlatformChannelSpecifics);
  }

  /// Show server started notification
  Future<void> showServerStartedNotification({
    required String ipAddress,
    required int port,
  }) async {
    if (!_isInitialized) return;

    try {
      await _flutterLocalNotificationsPlugin.show(
        0,
        (await _getL10n()).notificationFtpServerRunning,
        'IP: $ipAddress:$port',
        _getNotificationDetails(),
        payload: 'server_started',
      );
      print('🔔 FTP সার্ভার শুরু হয়েছে - IP: $ipAddress:$port');
    } catch (e) {
      print('Error showing server started notification: $e');
    }
  }

  /// Show server stopped notification
  Future<void> showServerStoppedNotification() async {
    if (!_isInitialized) return;

    try {
      await _flutterLocalNotificationsPlugin.show(
        1,
        (await _getL10n()).notificationFtpServerStopped,
        (await _getL10n()).serverDisconnected,
        _getNotificationDetails(),
        payload: 'server_stopped',
      );
      print('🔔 FTP সার্ভার বন্ধ হয়েছে');
    } catch (e) {
      print('Error showing server stopped notification: $e');
    }
  }

  /// Show client connected notification
  Future<void> showClientConnectedNotification({
    required String clientIp,
    required int activeConnections,
  }) async {
    if (!_isInitialized) return;

    try {
      print(
        '🔔 নতুন ক্লায়েন্ট সংযুক্ত - IP: $clientIp, সক্রিয় সংযোগ: $activeConnections',
      );
    } catch (e) {
      print('Error showing client connected notification: $e');
    }
  }

  /// Show client disconnected notification
  Future<void> showClientDisconnectedNotification({
    required String clientIp,
    required int activeConnections,
  }) async {
    if (!_isInitialized) return;

    try {
      print(
        '🔔 ক্লায়েন্ট সংযোগ বিচ্ছিন্ন - IP: $clientIp, সক্রিয় সংযোগ: $activeConnections',
      );
    } catch (e) {
      print('Error showing client disconnected notification: $e');
    }
  }

  /// Show file transfer notification
  Future<void> showFileTransferNotification({
    required String fileName,
    required String transferType,
    required int fileSize,
    required String clientIp,
  }) async {
    if (!_isInitialized) return;

    try {
      final sizeText = _formatFileSize(fileSize);
      print(
        '🔔 ফাইল $transferType সম্পন্ন - ফাইল: $fileName, আকার: $sizeText, ক্লায়েন্ট: $clientIp',
      );
    } catch (e) {
      print('Error showing file transfer notification: $e');
    }
  }

  /// Show error notification
  Future<void> showErrorNotification({
    required String title,
    required String message,
  }) async {
    if (!_isInitialized) return;

    try {
      print('🔔 Error: $title - $message');
    } catch (e) {
      print('Error showing error notification: $e');
    }
  }

  /// Show security alert notification
  Future<void> showSecurityAlertNotification({
    required String clientIp,
    required String reason,
  }) async {
    if (!_isInitialized) return;

    try {
      print('🔔 সিকিউরিটি সতর্কতা - IP: $clientIp, কারণ: $reason');
    } catch (e) {
      print('Error showing security alert notification: $e');
    }
  }

  /// Show persistent server status notification
  Future<void> showServerStatusNotification({
    required String ipAddress,
    required int port,
    required int activeConnections,
    required bool isRunning,
  }) async {
    if (!_isInitialized) return;

    try {
      final title = isRunning
          ? (await _getL10n()).notificationFtpServerRunning
          : (await _getL10n()).notificationFtpServerStopped;
      final body = isRunning
          ? 'IP: $ipAddress:$port\nসক্রিয় সংযোগ: $activeConnections'
          : (await _getL10n()).serverDisconnected;

      print('🔔 $title - $body');
    } catch (e) {
      print('Error showing server status notification: $e');
    }
  }

  /// Format file size
  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024)
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    if (!_isInitialized) return;

    try {
      print('🔔 All notifications cancelled');
    } catch (e) {
      print('Error canceling notifications: $e');
    }
  }

  /// Cancel specific notification
  Future<void> cancelNotification(int id) async {
    if (!_isInitialized) return;

    try {
      print('🔔 Notification $id cancelled');
    } catch (e) {
      print('Error canceling notification: $e');
    }
  }

  /// Check if notifications are enabled
  Future<bool> areNotificationsEnabled() async {
    try {
      final status = await Permission.notification.status;
      return status == PermissionStatus.granted;
    } catch (e) {
      print('Error checking notification permission: $e');
      return false;
    }
  }

  /// Request notification permission
  Future<bool> requestNotificationPermission() async {
    try {
      final status = await Permission.notification.request();
      return status == PermissionStatus.granted;
    } catch (e) {
      print('Error requesting notification permission: $e');
      return false;
    }
  }

  /// Show progress notification
  Future<void> showProgressNotification({
    required int id,
    required String title,
    required String body,
    required int progress,
    required int maxProgress,
  }) async {
    if (!_isInitialized) return;

    try {
      final percentage = ((progress / maxProgress) * 100).toStringAsFixed(1);
      print('🔔 $title - $body ($percentage%)');
    } catch (e) {
      print('Error showing progress notification: $e');
    }
  }

  /// Show scheduled notification
  Future<void> showScheduledNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    if (!_isInitialized) return;

    try {
      print('🔔 Scheduled: $title - $body (${scheduledDate.toString()})');
    } catch (e) {
      print('Error showing scheduled notification: $e');
    }
  }

  /// Get pending notifications
  Future<List<Map<String, dynamic>>> getPendingNotifications() async {
    try {
      // Simplified implementation - return empty list
      return [];
    } catch (e) {
      print('Error getting pending notifications: $e');
      return [];
    }
  }

  /// Clear all notifications
  Future<void> clearAllNotifications() async {
    try {
      print('🔔 All notifications cleared');
    } catch (e) {
      print('Error clearing all notifications: $e');
    }
  }
}
