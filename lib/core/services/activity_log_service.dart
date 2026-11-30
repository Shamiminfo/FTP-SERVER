import 'dart:convert';
import 'package:ftp_09_14_20225/core/database/database_helper.dart';
import 'package:ftp_09_14_20225/core/models/activity_log_model.dart';

class ActivityLogService {
  static final ActivityLogService _instance = ActivityLogService._internal();
  factory ActivityLogService() => _instance;
  ActivityLogService._internal();

  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  /// Insert an activity log entry
  Future<void> log({
    required String username,
    required String action,
    String? filePath,
    required String protocol,
    required String result,
    String? clientIp,
  }) async {
    try {
      final logModel = ActivityLogModel(
        username: username,
        action: action,
        filePath: filePath,
        protocol: protocol,
        result: result,
        clientIp: clientIp,
      );
      await _dbHelper.insertActivityLog(logModel.toMap());
    } catch (e) {
      print('Error logging activity: $e');
    }
  }

  /// Get filtered logs
  Future<List<ActivityLogModel>> getLogs({
    String? protocol,
    String? action,
    String? result,
    String? username,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 200,
    int offset = 0,
  }) async {
    try {
      final maps = await _dbHelper.getFilteredActivityLogs(
        protocol: protocol,
        action: action,
        result: result,
        username: username,
        startDate: startDate,
        endDate: endDate,
        limit: limit,
        offset: offset,
      );
      return maps.map((m) => ActivityLogModel.fromMap(m)).toList();
    } catch (e) {
      print('Error fetching logs: $e');
      return [];
    }
  }

  /// Clear all activity logs
  Future<int> clearLogs() async {
    try {
      return await _dbHelper.clearActivityLogs();
    } catch (e) {
      print('Error clearing logs: $e');
      return 0;
    }
  }

  /// Prune logs older than specified days (default 30 per PRD)
  Future<int> pruneOldLogs({int days = 30}) async {
    try {
      return await _dbHelper.pruneOldActivityLogs(days);
    } catch (e) {
      print('Error pruning logs: $e');
      return 0;
    }
  }

  /// Export logs as CSV format string
  Future<String> exportToCsv({
    String? protocol,
    String? action,
    String? result,
    String? username,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final logs = await getLogs(
      protocol: protocol,
      action: action,
      result: result,
      username: username,
      startDate: startDate,
      endDate: endDate,
      limit: 10000,
    );

    final buffer = StringBuffer();
    // CSV Header
    buffer.writeln(
      'ID,Timestamp,Username,Action,File Path,Protocol,Result,Client IP',
    );

    for (final log in logs) {
      final escId = _escapeCsv(log.id);
      final escTime = _escapeCsv(log.timestamp.toIso8601String());
      final escUser = _escapeCsv(log.username);
      final escAction = _escapeCsv(log.action);
      final escPath = _escapeCsv(log.filePath ?? '');
      final escProtocol = _escapeCsv(log.protocol);
      final escResult = _escapeCsv(log.result);
      final escIp = _escapeCsv(log.clientIp ?? '');

      buffer.writeln(
        '$escId,$escTime,$escUser,$escAction,$escPath,$escProtocol,$escResult,$escIp',
      );
    }

    return buffer.toString();
  }

  /// Export logs as formatted JSON string
  Future<String> exportToJson({
    String? protocol,
    String? action,
    String? result,
    String? username,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final logs = await getLogs(
      protocol: protocol,
      action: action,
      result: result,
      username: username,
      startDate: startDate,
      endDate: endDate,
      limit: 10000,
    );

    final list = logs.map((l) => l.toMap()).toList();
    return const JsonEncoder.withIndent('  ').convert(list);
  }

  String _escapeCsv(String val) {
    if (val.contains(',') || val.contains('"') || val.contains('\n')) {
      return '"${val.replaceAll('"', '""')}"';
    }
    return val;
  }
}
