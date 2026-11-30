import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle, MethodChannel;
import 'user_management_service.dart';
import 'file_lock_service.dart';
import 'session_manager_service.dart';
import '../models/user_model.dart';
import '../database/database_helper.dart';

class WebServerService {
  static final WebServerService _instance = WebServerService._internal();
  factory WebServerService() => _instance;
  WebServerService._internal();

  static const MethodChannel _ftpServerChannel = MethodChannel(
    'ftp_server_channel',
  );
  final UserManagementService _userService = UserManagementService();
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final FileLockService _fileLockService = FileLockService();
  final SessionManagerService _sessionManager = SessionManagerService();

  final Map<String, int> _failedLoginAttempts = {};
  final Map<String, DateTime> _lastLoginAttemptTime = {};

  HttpServer? _server;
  bool _isRunning = false;
  bool _isSecure = false;
  int _port = 8080;
  String _ipAddress = '0.0.0.0';

  bool get isRunning => _isRunning;
  bool get isSecure => _isSecure;
  int get port => _port;
  String get ipAddress => _ipAddress;
  String get url => '${_isSecure ? "https" : "http"}://$_ipAddress:$_port';
  int get activeConnectionCount => _sessionManager.activeSessionCount;

  /// Start HTTP or HTTPS Web Server
  Future<bool> startServer({
    String ipAddress = '0.0.0.0',
    int port = 8080,
    bool secure = false,
    String? certPath,
    String? keyPath,
  }) async {
    if (_isRunning) return true;

    _ipAddress = ipAddress;
    _port = port;
    _isSecure = secure;

    try {
      try {
        await _userService.initialize();
      } catch (e) {
        print('Warning initializing user service for web server: $e');
      }

      if (secure) {
        final secContext = await _getSecurityContext(certPath, keyPath);
        if (secContext == null) {
          throw Exception(
            'SSL Certificate or Private Key not found. Cannot start HTTPS server.',
          );
        }
        _server = await HttpServer.bindSecure(
          InternetAddress.anyIPv4,
          _port,
          secContext,
        );
        print('🔒 HTTPS Web Server listening at https://$_ipAddress:$_port');
      } else {
        _server = await HttpServer.bind(InternetAddress.anyIPv4, _port);
        print('🌐 HTTP Web Server listening at http://$_ipAddress:$_port');
      }

      _isRunning = true;
      _server!.listen(_handleRequest);
      return true;
    } catch (e) {
      print('❌ Failed to start Web Server on port $_port: $e');
      _isRunning = false;
      _server = null;
      return false;
    }
  }

  Future<SecurityContext?> _getSecurityContext(
    String? certPath,
    String? keyPath,
  ) async {
    final context = SecurityContext();

    // 1. Explicit file paths provided
    if (certPath != null &&
        File(certPath).existsSync() &&
        keyPath != null &&
        File(keyPath).existsSync()) {
      context.useCertificateChain(certPath);
      context.usePrivateKey(keyPath);
      return context;
    }

    // 2. Load from Flutter asset bundle (crucial for Android APK, iOS, and release builds)
    try {
      final certByteData = await rootBundle.load(
        'assets/certificates/server.crt',
      );
      final keyByteData = await rootBundle.load(
        'assets/certificates/server.key',
      );
      context.useCertificateChainBytes(certByteData.buffer.asUint8List());
      context.usePrivateKeyBytes(keyByteData.buffer.asUint8List());
      print('🔒 Loaded SSL certificates from Flutter asset bundle');
      return context;
    } catch (e) {
      print('Warning: Failed to load SSL certificates from rootBundle: $e');
    }

    // 3. Fallback to local filesystem paths (e.g. running from root directory in tests)
    final certFile = File('assets/certificates/server.crt');
    final keyFile = File('assets/certificates/server.key');
    if (certFile.existsSync() && keyFile.existsSync()) {
      context.useCertificateChain(certFile.path);
      context.usePrivateKey(keyFile.path);
      print('🔒 Loaded SSL certificates from local filesystem');
      return context;
    }

    print('❌ No SSL certificates found for HTTPS');
    return null;
  }

  /// Stop HTTP Web Server
  Future<bool> stopServer() async {
    if (!_isRunning || _server == null) {
      _isRunning = false;
      return true;
    }

    try {
      await _server!.close(force: true);
      _server = null;
      _isRunning = false;
      _sessionManager.clearAllSessions();
      _fileLockService.clearAllLocks();
      print('🛑 Web Server stopped');
      return true;
    } catch (e) {
      print('Error stopping Web Server: $e');
      return false;
    }
  }

  /// Handle incoming HTTP request
  Future<void> _handleRequest(HttpRequest request) async {
    // Secure CORS handling (only allow local network origins, prevent public CSRF)
    final origin = request.headers.value('Origin');
    if (origin != null) {
      final uri = Uri.tryParse(origin);
      if (uri != null &&
          (uri.host == 'localhost' ||
              uri.host == '127.0.0.1' ||
              uri.host == _ipAddress ||
              uri.host.startsWith('192.168.') ||
              uri.host.startsWith('172.') ||
              uri.host.startsWith('10.'))) {
        request.response.headers.add('Access-Control-Allow-Origin', origin);
      }
    }
    request.response.headers.add(
      'Access-Control-Allow-Methods',
      'GET, POST, OPTIONS',
    );
    request.response.headers.add(
      'Access-Control-Allow-Headers',
      'Content-Type, Authorization',
    );

    if (request.method == 'OPTIONS') {
      request.response.statusCode = HttpStatus.ok;
      await request.response.close();
      return;
    }

    final path = request.uri.path;

    try {
      if (path == '/' || path == '/index.html') {
        await _serveWebClient(request);
      } else if (path == '/api/login' && request.method == 'POST') {
        await _handleApiLogin(request);
      } else if (path == '/api/logout' && request.method == 'POST') {
        await _handleApiLogout(request);
      } else if (path == '/api/me' && request.method == 'GET') {
        await _handleApiMe(request);
      } else if (path == '/api/files' && request.method == 'GET') {
        await _handleApiListFiles(request);
      } else if ((path == '/api/download' || path == '/api/raw') &&
          request.method == 'GET') {
        final isInline =
            path == '/api/raw' ||
            request.uri.queryParameters['inline'] == 'true';
        await _handleApiDownload(request, isInline: isInline);
      } else if (path == '/api/upload' && request.method == 'POST') {
        await _handleApiUpload(request);
      } else if (path == '/api/save' && request.method == 'POST') {
        await _handleApiSaveFile(request);
      } else if (path == '/api/mkdir' && request.method == 'POST') {
        await _handleApiMkdir(request);
      } else if (path == '/api/rename' && request.method == 'POST') {
        await _handleApiRename(request);
      } else if (path == '/api/delete' && request.method == 'POST') {
        await _handleApiDelete(request);
      } else {
        request.response.statusCode = HttpStatus.notFound;
        request.response.write('Not Found');
        await request.response.close();
      }
    } catch (e) {
      print('Error handling web request ($path): $e');
      try {
        request.response.statusCode = HttpStatus.internalServerError;
        request.response.write(jsonEncode({'error': e.toString()}));
        await request.response.close();
      } catch (_) {}
    }
  }

  // --- Session Management ---

  UserModel? _authenticateSession(HttpRequest request) {
    String? token;
    final authHeader = request.headers.value('Authorization');
    if (authHeader != null && authHeader.startsWith('Bearer ')) {
      token = authHeader.substring(7).trim();
    } else {
      token = request.uri.queryParameters['token'];
    }

    if (token == null) return null;
    return _sessionManager.validateSession(token);
  }

  // --- API Handlers ---

  Future<void> _handleApiLogin(HttpRequest request) async {
    final clientIp =
        request.connectionInfo?.remoteAddress.address ?? '127.0.0.1';

    // Brute-force rate limiting (Domain E: Authentication Security)
    if (_isIpBlocked(clientIp)) {
      _sendJson(request, HttpStatus.tooManyRequests, {
        'success': false,
        'error':
            'Too many failed login attempts. Please wait 1 minute before trying again.',
      });
      return;
    }

    // Bounded request body reading to prevent OOM attacks (max 32KB)
    final content = await _readRequestBodyWithLimit(request, maxBytes: 32768);
    if (content == null) {
      _sendJson(request, HttpStatus.requestEntityTooLarge, {
        'success': false,
        'error': 'Request payload too large',
      });
      return;
    }

    Map<String, dynamic> body;
    try {
      body = jsonDecode(content);
    } catch (_) {
      _sendJson(request, HttpStatus.badRequest, {
        'success': false,
        'error': 'Invalid JSON format',
      });
      return;
    }

    final username = (body['username'] ?? '').toString().trim();
    final password = (body['password'] ?? '').toString();

    final user = await _userService.authenticate(username, password);
    if (user == null) {
      _recordFailedLogin(clientIp);
      _sendJson(request, HttpStatus.unauthorized, {
        'success': false,
        'error': 'Invalid username or password',
      });
      return;
    }

    // Clear failed attempts counter upon successful authentication
    _clearFailedLogin(clientIp);

    // Enforce maxConnections limit (Domain J & D)
    final activeSessions = _sessionManager.getUserActiveSessionCount(
      user.username,
    );
    if (user.maxConnections > 0 && activeSessions >= user.maxConnections) {
      _sendJson(request, HttpStatus.tooManyRequests, {
        'success': false,
        'error':
            'Maximum active connections limit reached (${user.maxConnections}). Please disconnect other active sessions before logging in.',
      });
      return;
    }

    final userAgent = request.headers.value('User-Agent') ?? 'Web Browser';
    final session = _sessionManager.createSession(
      user: user,
      clientIp: clientIp,
      protocol: _isSecure ? 'HTTPS' : 'HTTP',
      userAgent: userAgent,
    );

    // Record activity log
    _logActivity(user.username, 'Login', 'Web Interface', 'Success', request);

    _sendJson(request, HttpStatus.ok, {
      'success': true,
      'token': session.token,
      'user': {
        'id': user.id,
        'username': user.username,
        'email': user.email,
        'permissions': user.permissions,
        'rootPath': user.rootPath,
      },
    });
  }

  Future<void> _handleApiLogout(HttpRequest request) async {
    final user = _authenticateSession(request);
    if (user != null) {
      final authHeader = request.headers.value('Authorization');
      final token =
          authHeader?.replaceFirst('Bearer ', '').trim() ??
          request.uri.queryParameters['token'];
      if (token != null) _sessionManager.revokeSession(token);
      _logActivity(
        user.username,
        'Logout',
        'Web Interface',
        'Success',
        request,
      );
    }
    _sendJson(request, HttpStatus.ok, {'success': true});
  }

  Future<void> _handleApiMe(HttpRequest request) async {
    final user = _authenticateSession(request);
    if (user == null) {
      _sendJson(request, HttpStatus.unauthorized, {'error': 'Unauthorized'});
      return;
    }

    _sendJson(request, HttpStatus.ok, {
      'user': {
        'id': user.id,
        'username': user.username,
        'email': user.email,
        'permissions': user.permissions,
        'rootPath': user.rootPath,
      },
    });
  }

  Future<void> _handleApiListFiles(HttpRequest request) async {
    final user = _authenticateSession(request);
    if (user == null) {
      _sendJson(request, HttpStatus.unauthorized, {'error': 'Unauthorized'});
      return;
    }

    if (!user.hasPermission('View Directory')) {
      _sendJson(request, HttpStatus.forbidden, {
        'error': 'Permission denied: View Directory',
      });
      return;
    }

    String reqPath = request.uri.queryParameters['path'] ?? '';
    final root = user.rootPath ?? '/storage/emulated/0';
    String targetPath = reqPath.isEmpty ? root : reqPath;

    if (!_isSafeSubPath(targetPath, root)) {
      _sendJson(request, HttpStatus.forbidden, {
        'error': 'Access denied: outside allowed root',
      });
      return;
    }

    final dir = Directory(targetPath);
    if (!await dir.exists()) {
      _sendJson(request, HttpStatus.notFound, {'error': 'Directory not found'});
      return;
    }

    List<Map<String, dynamic>> items = [];
    try {
      final entities = await dir.list().toList();
      for (var entity in entities) {
        final stat = await entity.stat();
        final name = entity.path.split(Platform.pathSeparator).last;
        if (name.startsWith('.') && name != '..')
          continue; // Skip hidden by default

        items.add({
          'name': name,
          'path': entity.path,
          'isDirectory': entity is Directory,
          'size': entity is File ? stat.size : 0,
          'modified': stat.modified.toIso8601String(),
        });
      }

      // Sort directories first, then alphabetically
      items.sort((a, b) {
        if (a['isDirectory'] && !b['isDirectory']) return -1;
        if (!a['isDirectory'] && b['isDirectory']) return 1;
        return (a['name'] as String).toLowerCase().compareTo(
          (b['name'] as String).toLowerCase(),
        );
      });

      _sendJson(request, HttpStatus.ok, {
        'path': targetPath,
        'root': root,
        'canGoUp': targetPath != root && targetPath.length > root.length,
        'items': items,
      });
    } catch (e) {
      _sendJson(request, HttpStatus.internalServerError, {
        'error': 'Failed to list directory: $e',
      });
    }
  }

  Future<void> _handleApiDownload(
    HttpRequest request, {
    bool isInline = false,
  }) async {
    final user = _authenticateSession(request);
    if (user == null) {
      _sendJson(request, HttpStatus.unauthorized, {'error': 'Unauthorized'});
      return;
    }

    if (!isInline && !user.hasPermission('Download')) {
      _sendJson(request, HttpStatus.forbidden, {
        'error': 'Permission denied: Download',
      });
      return;
    }
    if (isInline &&
        !user.hasPermission('Download') &&
        !user.hasPermission('View Directory')) {
      _sendJson(request, HttpStatus.forbidden, {
        'error': 'Permission denied: View Directory or Download',
      });
      return;
    }

    final filePath = request.uri.queryParameters['path'] ?? '';
    final root = user.rootPath ?? '/storage/emulated/0';

    if (!_isSafeSubPath(filePath, root)) {
      _sendJson(request, HttpStatus.forbidden, {
        'error': 'Access denied: outside allowed root',
      });
      return;
    }

    final file = File(filePath);
    if (!await file.exists()) {
      _sendJson(request, HttpStatus.notFound, {'error': 'File not found'});
      return;
    }

    // Acquire Shared Lock for reading/downloading (Domain G: Concurrency)
    final lockAcquired = _fileLockService.acquireSharedLock(
      filePath,
      owner: user.username,
    );
    if (!lockAcquired) {
      _sendJson(request, HttpStatus.locked, {
        'error':
            'File is currently locked by another operation (e.g. upload or modification).',
      });
      return;
    }

    try {
      final fileName = file.path.split(Platform.pathSeparator).last;
      final totalLength = await file.length();
      final contentType = _getContentType(filePath);

      request.response.headers.set('Accept-Ranges', 'bytes');
      request.response.headers.contentType = contentType;

      if (isInline) {
        request.response.headers.set(
          'Content-Disposition',
          'inline; filename="$fileName"',
        );
      } else {
        request.response.headers.set(
          'Content-Disposition',
          'attachment; filename="$fileName"',
        );
      }

      // Support HTTP Range requests (crucial for streaming video, audio seeking, and PDF progressive loading)
      final rangeHeader = request.headers.value('range');
      if (rangeHeader != null && rangeHeader.startsWith('bytes=')) {
        try {
          final match = RegExp(r'bytes=(\d*)-(\d*)').firstMatch(rangeHeader);
          if (match != null) {
            int start = (match.group(1) != null && match.group(1)!.isNotEmpty)
                ? int.parse(match.group(1)!)
                : 0;
            int end = (match.group(2) != null && match.group(2)!.isNotEmpty)
                ? int.parse(match.group(2)!)
                : totalLength - 1;

            if (start > end || start >= totalLength) {
              request.response.statusCode =
                  HttpStatus.requestedRangeNotSatisfiable;
              request.response.headers.set(
                'Content-Range',
                'bytes */$totalLength',
              );
              await request.response.close();
              return;
            }

            if (end >= totalLength) {
              end = totalLength - 1;
            }

            final contentLength = end - start + 1;
            request.response.statusCode = HttpStatus.partialContent;
            request.response.headers.set(
              'Content-Range',
              'bytes $start-$end/$totalLength',
            );
            request.response.headers.contentLength = contentLength;

            _logActivity(
              user.username,
              isInline ? 'Preview' : 'Download',
              filePath,
              'Partial Content',
              request,
            );
            await file.openRead(start, end + 1).pipe(request.response);
            return;
          }
        } catch (e) {
          // Fall back to full content stream
        }
      }

      request.response.statusCode = HttpStatus.ok;
      request.response.headers.contentLength = totalLength;

      _logActivity(
        user.username,
        isInline ? 'Preview' : 'Download',
        filePath,
        'Success',
        request,
      );
      await file.openRead().pipe(request.response);
    } finally {
      _fileLockService.releaseSharedLock(filePath);
    }
  }

  ContentType _getContentType(String filePath) {
    final ext = filePath.split('.').last.toLowerCase();
    switch (ext) {
      // Images
      case 'jpg':
      case 'jpeg':
        return ContentType('image', 'jpeg');
      case 'png':
        return ContentType('image', 'png');
      case 'gif':
        return ContentType('image', 'gif');
      case 'webp':
        return ContentType('image', 'webp');
      case 'svg':
        return ContentType('image', 'svg+xml');
      case 'bmp':
        return ContentType('image', 'bmp');
      case 'ico':
        return ContentType('image', 'x-icon');

      // Video
      case 'mp4':
        return ContentType('video', 'mp4');
      case 'webm':
        return ContentType('video', 'webm');
      case 'ogg':
      case 'ogv':
        return ContentType('video', 'ogg');
      case 'mov':
        return ContentType('video', 'quicktime');
      case 'mkv':
        return ContentType('video', 'x-matroska');
      case 'avi':
        return ContentType('video', 'x-msvideo');

      // Audio
      case 'mp3':
        return ContentType('audio', 'mpeg');
      case 'wav':
        return ContentType('audio', 'wav');
      case 'oga':
      case 'opus':
        return ContentType('audio', 'ogg');
      case 'm4a':
      case 'aac':
        return ContentType('audio', 'mp4');
      case 'flac':
        return ContentType('audio', 'flac');

      // Documents
      case 'pdf':
        return ContentType('application', 'pdf');

      // Web & Text
      case 'html':
      case 'htm':
        return ContentType('text', 'html', charset: 'utf-8');
      case 'css':
        return ContentType('text', 'css', charset: 'utf-8');
      case 'js':
      case 'mjs':
        return ContentType('application', 'javascript', charset: 'utf-8');
      case 'json':
        return ContentType('application', 'json', charset: 'utf-8');
      case 'xml':
        return ContentType('application', 'xml', charset: 'utf-8');
      case 'txt':
      case 'log':
        return ContentType('text', 'plain', charset: 'utf-8');
      case 'md':
        return ContentType('text', 'markdown', charset: 'utf-8');
      case 'csv':
        return ContentType('text', 'csv', charset: 'utf-8');

      // Programming Languages & Config
      case 'dart':
      case 'java':
      case 'py':
      case 'c':
      case 'cpp':
      case 'h':
      case 'sh':
      case 'bat':
      case 'yaml':
      case 'yml':
      case 'sql':
        return ContentType('text', 'plain', charset: 'utf-8');

      default:
        return ContentType.binary;
    }
  }

  Future<void> _handleApiUpload(HttpRequest request) async {
    final user = _authenticateSession(request);
    if (user == null) {
      _sendJson(request, HttpStatus.unauthorized, {'error': 'Unauthorized'});
      return;
    }

    if (!user.hasPermission('Upload')) {
      _sendJson(request, HttpStatus.forbidden, {
        'error': 'Permission denied: Upload',
      });
      return;
    }

    final targetDir =
        request.uri.queryParameters['path'] ??
        (user.rootPath ?? '/storage/emulated/0');
    final rawFileName =
        request.uri.queryParameters['filename'] ?? 'uploaded_file';
    final root = user.rootPath ?? '/storage/emulated/0';

    if (!_isSafeSubPath(targetDir, root)) {
      _sendJson(request, HttpStatus.forbidden, {
        'error': 'Access denied: outside root directory',
      });
      return;
    }

    // Sanitize filename to eliminate directory traversal vectors (Domain F & SEC-01)
    String fileName = rawFileName.replaceAll('\\', '/');
    if (fileName.contains('/')) {
      fileName = fileName.split('/').last;
    }
    fileName = fileName.trim();
    if (fileName.isEmpty ||
        fileName == '.' ||
        fileName == '..' ||
        fileName.contains('..')) {
      _sendJson(request, HttpStatus.badRequest, {
        'error': 'Invalid or illegal filename',
      });
      return;
    }

    final destPath = '$targetDir${Platform.pathSeparator}$fileName';
    if (!_isSafeSubPath(destPath, root)) {
      _sendJson(request, HttpStatus.forbidden, {
        'error': 'Access denied: target path escapes root directory',
      });
      return;
    }

    // Acquire Exclusive Lock on target file (Domain G: Concurrency)
    final lockAcquired = _fileLockService.acquireExclusiveLock(
      destPath,
      owner: user.username,
    );
    if (!lockAcquired) {
      _sendJson(request, HttpStatus.locked, {
        'error':
            'Cannot upload: destination file is currently in use or being transferred.',
      });
      return;
    }

    // Atomic upload staging using .tmp file (Domain H: Consistency)
    final tempFileName =
        '.upload_${DateTime.now().millisecondsSinceEpoch}_$fileName.tmp';
    final tempPath = '$targetDir${Platform.pathSeparator}$tempFileName';
    final tempFile = File(tempPath);
    final sink = tempFile.openWrite();

    int totalBytes = 0;
    final isUnlimited =
        user.maxFileSize <= 0 ||
        user.hasPermission('UploadLargeFile') ||
        user.hasPermission('LargeFile');
    final maxBytes = user.maxFileSize * 1024 * 1024;

    try {
      await for (var chunk in request) {
        totalBytes += chunk.length;
        if (!isUnlimited && totalBytes > maxBytes) {
          await sink.close();
          if (await tempFile.exists()) await tempFile.delete();
          _sendJson(request, HttpStatus.badRequest, {
            'error': 'File exceeds user max size limit (${user.maxFileSize}MB)',
          });
          return;
        }
        sink.add(chunk);
      }
      await sink.close();

      // Atomic rename from temp file to final destination
      if (await File(destPath).exists()) {
        await File(destPath).delete();
      }
      await tempFile.rename(destPath);

      _logActivity(user.username, 'Upload', destPath, 'Success', request);
      _notifyMediaScanner(destPath);
      _sendJson(request, HttpStatus.ok, {'success': true, 'file': fileName});
    } catch (e) {
      await sink.close();
      if (await tempFile.exists()) {
        try {
          await tempFile.delete();
        } catch (_) {}
      }
      _sendJson(request, HttpStatus.internalServerError, {
        'error': 'Upload failed: $e',
      });
    } finally {
      _fileLockService.releaseExclusiveLock(destPath);
    }
  }

  Future<void> _handleApiMkdir(HttpRequest request) async {
    final user = _authenticateSession(request);
    if (user == null) {
      _sendJson(request, HttpStatus.unauthorized, {'error': 'Unauthorized'});
      return;
    }

    if (!user.hasPermission('Create Folder')) {
      _sendJson(request, HttpStatus.forbidden, {
        'error': 'Permission denied: Create Folder',
      });
      return;
    }

    final content = await _readRequestBodyWithLimit(request, maxBytes: 16384);
    if (content == null) {
      _sendJson(request, HttpStatus.requestEntityTooLarge, {
        'error': 'Payload too large',
      });
      return;
    }

    Map<String, dynamic> body;
    try {
      body = jsonDecode(content);
    } catch (_) {
      _sendJson(request, HttpStatus.badRequest, {
        'error': 'Invalid JSON format',
      });
      return;
    }

    final parentPath =
        body['parentPath'] ?? (user.rootPath ?? '/storage/emulated/0');
    final folderName = (body['name'] ?? '').toString().trim();
    final root = user.rootPath ?? '/storage/emulated/0';

    if (folderName.isEmpty ||
        folderName == '.' ||
        folderName == '..' ||
        folderName.contains('..') ||
        folderName.contains('/') ||
        folderName.contains('\\')) {
      _sendJson(request, HttpStatus.badRequest, {
        'error': 'Invalid folder name',
      });
      return;
    }

    final targetPath = '$parentPath${Platform.pathSeparator}$folderName';
    if (!_isSafeSubPath(targetPath, root)) {
      _sendJson(request, HttpStatus.forbidden, {
        'error': 'Access denied: outside root',
      });
      return;
    }

    final dir = Directory(targetPath);
    if (await dir.exists()) {
      _sendJson(request, HttpStatus.badRequest, {
        'error': 'Folder already exists',
      });
      return;
    }

    await dir.create(recursive: true);
    _logActivity(
      user.username,
      'Create Folder',
      targetPath,
      'Success',
      request,
    );
    _sendJson(request, HttpStatus.ok, {'success': true, 'path': targetPath});
  }

  Future<void> _handleApiRename(HttpRequest request) async {
    final user = _authenticateSession(request);
    if (user == null) {
      _sendJson(request, HttpStatus.unauthorized, {'error': 'Unauthorized'});
      return;
    }

    if (!user.hasPermission('Rename')) {
      _sendJson(request, HttpStatus.forbidden, {
        'error': 'Permission denied: Rename',
      });
      return;
    }

    final content = await _readRequestBodyWithLimit(request, maxBytes: 16384);
    if (content == null) {
      _sendJson(request, HttpStatus.requestEntityTooLarge, {
        'error': 'Payload too large',
      });
      return;
    }

    Map<String, dynamic> body;
    try {
      body = jsonDecode(content);
    } catch (_) {
      _sendJson(request, HttpStatus.badRequest, {
        'error': 'Invalid JSON format',
      });
      return;
    }

    final oldPath = (body['oldPath'] ?? '').toString();
    final newName = (body['newName'] ?? '').toString().trim();
    final root = user.rootPath ?? '/storage/emulated/0';

    if (newName.isEmpty ||
        newName == '.' ||
        newName == '..' ||
        newName.contains('..') ||
        newName.contains('/') ||
        newName.contains('\\')) {
      _sendJson(request, HttpStatus.badRequest, {
        'error': 'Invalid destination name',
      });
      return;
    }

    if (!_isSafeSubPath(oldPath, root)) {
      _sendJson(request, HttpStatus.forbidden, {'error': 'Access denied'});
      return;
    }

    final parent = File(oldPath).parent.path;
    final newPath = '$parent${Platform.pathSeparator}$newName';
    if (!_isSafeSubPath(newPath, root)) {
      _sendJson(request, HttpStatus.forbidden, {
        'error': 'Access denied: destination outside root',
      });
      return;
    }

    // Acquire Exclusive Lock on old and new paths (Domain G)
    final oldLocked = _fileLockService.acquireExclusiveLock(
      oldPath,
      owner: user.username,
    );
    if (!oldLocked) {
      _sendJson(request, HttpStatus.locked, {
        'error': 'Original file/folder is currently in use',
      });
      return;
    }

    final newLocked = _fileLockService.acquireExclusiveLock(
      newPath,
      owner: user.username,
    );
    if (!newLocked) {
      _fileLockService.releaseExclusiveLock(oldPath);
      _sendJson(request, HttpStatus.locked, {
        'error': 'Destination file/folder name is currently locked',
      });
      return;
    }

    try {
      if (FileSystemEntity.typeSync(oldPath) ==
          FileSystemEntityType.directory) {
        await Directory(oldPath).rename(newPath);
      } else {
        await File(oldPath).rename(newPath);
      }

      _logActivity(
        user.username,
        'Rename',
        '$oldPath -> $newName',
        'Success',
        request,
      );
      _notifyMediaScanner(newPath);
      _sendJson(request, HttpStatus.ok, {'success': true, 'newPath': newPath});
    } catch (e) {
      _sendJson(request, HttpStatus.internalServerError, {
        'error': 'Failed to rename: $e',
      });
    } finally {
      _fileLockService.releaseExclusiveLock(oldPath);
      _fileLockService.releaseExclusiveLock(newPath);
    }
  }

  Future<void> _handleApiSaveFile(HttpRequest request) async {
    final user = _authenticateSession(request);
    if (user == null) {
      _sendJson(request, HttpStatus.unauthorized, {'error': 'Unauthorized'});
      return;
    }

    if (!user.hasPermission('Upload')) {
      _sendJson(request, HttpStatus.forbidden, {
        'error': 'Permission denied: Upload',
      });
      return;
    }

    final isUnlimited =
        user.maxFileSize <= 0 ||
        user.hasPermission('UploadLargeFile') ||
        user.hasPermission('LargeFile');
    final maxBytes = isUnlimited
        ? 50 * 1024 * 1024
        : user.maxFileSize * 1024 * 1024;

    final content = await _readRequestBodyWithLimit(
      request,
      maxBytes: maxBytes,
    );
    if (content == null) {
      _sendJson(request, HttpStatus.requestEntityTooLarge, {
        'error': 'File content exceeds allowed size limit',
      });
      return;
    }

    Map<String, dynamic> body;
    try {
      body = jsonDecode(content);
    } catch (_) {
      _sendJson(request, HttpStatus.badRequest, {
        'error': 'Invalid JSON format',
      });
      return;
    }

    final filePath = (body['path'] ?? '').toString();
    final newContent = (body['content'] ?? '').toString();
    final root = user.rootPath ?? '/storage/emulated/0';

    if (!_isSafeSubPath(filePath, root)) {
      _sendJson(request, HttpStatus.forbidden, {'error': 'Access denied'});
      return;
    }

    final file = File(filePath);
    if (!await file.exists()) {
      _sendJson(request, HttpStatus.notFound, {'error': 'File not found'});
      return;
    }

    // Acquire Exclusive Lock for saving file (Domain G & H)
    final lockAcquired = _fileLockService.acquireExclusiveLock(
      filePath,
      owner: user.username,
    );
    if (!lockAcquired) {
      _sendJson(request, HttpStatus.locked, {
        'error': 'File is currently in use by another operation',
      });
      return;
    }

    final tempPath =
        '$filePath.save_${DateTime.now().millisecondsSinceEpoch}.tmp';
    final tempFile = File(tempPath);

    try {
      await tempFile.writeAsString(newContent, flush: true);
      if (await File(filePath).exists()) {
        await File(filePath).delete();
      }
      await tempFile.rename(filePath);

      _logActivity(user.username, 'Edit File', filePath, 'Success', request);
      _notifyMediaScanner(filePath);
      _sendJson(request, HttpStatus.ok, {'success': true});
    } catch (e) {
      if (await tempFile.exists()) {
        try {
          await tempFile.delete();
        } catch (_) {}
      }
      _sendJson(request, HttpStatus.internalServerError, {
        'error': 'Failed to save file: $e',
      });
    } finally {
      _fileLockService.releaseExclusiveLock(filePath);
    }
  }

  Future<void> _handleApiDelete(HttpRequest request) async {
    final user = _authenticateSession(request);
    if (user == null) {
      _sendJson(request, HttpStatus.unauthorized, {'error': 'Unauthorized'});
      return;
    }

    if (!user.hasPermission('Delete')) {
      _sendJson(request, HttpStatus.forbidden, {
        'error': 'Permission denied: Delete',
      });
      return;
    }

    final content = await _readRequestBodyWithLimit(request, maxBytes: 65536);
    if (content == null) {
      _sendJson(request, HttpStatus.requestEntityTooLarge, {
        'error': 'Payload too large',
      });
      return;
    }

    Map<String, dynamic> body;
    try {
      body = jsonDecode(content);
    } catch (_) {
      _sendJson(request, HttpStatus.badRequest, {
        'error': 'Invalid JSON format',
      });
      return;
    }

    final root = user.rootPath ?? '/storage/emulated/0';

    final List<String> pathsToDelete = [];
    if (body['paths'] is List) {
      for (var p in body['paths']) {
        if (p is String && p.isNotEmpty) pathsToDelete.add(p);
      }
    } else if (body['path'] is String && (body['path'] as String).isNotEmpty) {
      pathsToDelete.add(body['path'] as String);
    }

    if (pathsToDelete.isEmpty) {
      _sendJson(request, HttpStatus.badRequest, {
        'error': 'No path specified for deletion',
      });
      return;
    }

    int deletedCount = 0;
    final List<String> lockedFiles = [];

    for (final path in pathsToDelete) {
      if (!_isSafeSubPath(path, root) || path == root) {
        continue;
      }

      // Acquire Exclusive Lock before deleting (Domain G)
      final lockAcquired = _fileLockService.acquireExclusiveLock(
        path,
        owner: user.username,
      );
      if (!lockAcquired) {
        lockedFiles.add(path.split(Platform.pathSeparator).last);
        continue;
      }

      try {
        final type = FileSystemEntity.typeSync(path);
        if (type == FileSystemEntityType.directory) {
          await Directory(path).delete(recursive: true);
          deletedCount++;
          _logActivity(user.username, 'Delete', path, 'Success', request);
        } else if (type == FileSystemEntityType.file) {
          await File(path).delete();
          deletedCount++;
          _logActivity(user.username, 'Delete', path, 'Success', request);
        }
      } finally {
        _fileLockService.releaseExclusiveLock(path);
      }
    }

    if (lockedFiles.isNotEmpty && deletedCount == 0) {
      _sendJson(request, HttpStatus.locked, {
        'error':
            'File(s) locked by active downloads/transfers: ${lockedFiles.join(', ')}',
      });
      return;
    }

    _sendJson(request, HttpStatus.ok, {'success': true, 'count': deletedCount});
  }

  // --- Helper Methods ---

  bool _isIpBlocked(String ip) {
    final attempts = _failedLoginAttempts[ip] ?? 0;
    final lastTime = _lastLoginAttemptTime[ip];
    if (lastTime == null) return false;

    // Reset attempts after 60 seconds
    if (DateTime.now().difference(lastTime).inSeconds > 60) {
      _failedLoginAttempts.remove(ip);
      _lastLoginAttemptTime.remove(ip);
      return false;
    }
    return attempts >= 5;
  }

  void _recordFailedLogin(String ip) {
    _failedLoginAttempts[ip] = (_failedLoginAttempts[ip] ?? 0) + 1;
    _lastLoginAttemptTime[ip] = DateTime.now();
  }

  void _clearFailedLogin(String ip) {
    _failedLoginAttempts.remove(ip);
    _lastLoginAttemptTime.remove(ip);
  }

  Future<void> _notifyMediaScanner(String filePath) async {
    if (Platform.isAndroid) {
      try {
        await _ftpServerChannel.invokeMethod('scanMediaFile', {
          'path': filePath,
        });
      } catch (e) {
        // MethodChannel may be unbound in headless tests
      }
    }
  }

  Future<String?> _readRequestBodyWithLimit(
    HttpRequest request, {
    int maxBytes = 65536,
  }) async {
    final contentLength = request.contentLength;
    if (contentLength > maxBytes) {
      return null;
    }

    final buffer = BytesBuilder(copy: false);
    int totalBytes = 0;
    await for (final chunk in request) {
      totalBytes += chunk.length;
      if (totalBytes > maxBytes) {
        return null;
      }
      buffer.add(chunk);
    }
    try {
      return utf8.decode(buffer.takeBytes(), allowMalformed: false);
    } catch (_) {
      return null;
    }
  }

  bool _isSafeSubPath(String path, String root) {
    final cleanPath = path.replaceAll('\\', '/').replaceAll(RegExp(r'/+'), '/');
    final cleanRoot = root.replaceAll('\\', '/').replaceAll(RegExp(r'/+'), '/');
    if (cleanPath.contains('..')) return false; // Prevent path traversal
    if (cleanPath == cleanRoot) return true;
    final rootWithSlash = cleanRoot.endsWith('/') ? cleanRoot : '$cleanRoot/';
    return cleanPath.startsWith(rootWithSlash);
  }

  void _sendJson(HttpRequest request, int status, Map<String, dynamic> data) {
    request.response.statusCode = status;
    request.response.headers.contentType = ContentType.json;
    request.response.write(jsonEncode(data));
    request.response.close();
  }

  static int _logCounter = 0;

  void _logActivity(
    String username,
    String action,
    String filePath,
    String result,
    HttpRequest request,
  ) {
    final clientIp = request.connectionInfo?.remoteAddress.address ?? 'Unknown';
    try {
      _dbHelper.insertActivityLog({
        'id': 'log_${DateTime.now().millisecondsSinceEpoch}_${_logCounter++}',
        'username': username,
        'action': action,
        'file_path': filePath,
        'protocol': _isSecure ? 'HTTPS' : 'HTTP',
        'result': result,
        'client_ip': clientIp,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('Failed to record activity log: $e');
    }
  }

  /// Serves the complete, elegant responsive HTML5/CSS3/JS Single Page Web App
  Future<void> _serveWebClient(HttpRequest request) async {
    request.response.headers.contentType = ContentType.html;
    request.response.write(_htmlClientCode);
    await request.response.close();
  }

  static const String _htmlClientCode = r'''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Local Web File Manager</title>
  <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&family=JetBrains+Mono:wght@400;500&display=swap" rel="stylesheet">
  <style>
    :root {
      --primary: #6366F1;
      --primary-hover: #4F46E5;
      --primary-light: #818CF8;
      --primary-glow: rgba(99, 102, 241, 0.25);
      --bg: #090D16;
      --surface: #111827;
      --surface-hover: #1E293B;
      --surface-card: #141E33;
      --border: rgba(255, 255, 255, 0.08);
      --border-focus: rgba(99, 102, 241, 0.5);
      --text: #F8FAFC;
      --text-muted: #94A3B8;
      --danger: #EF4444;
      --danger-subtle: rgba(239, 68, 68, 0.15);
      --success: #10B981;
      --header-height: 60px;
    }
    * { box-sizing: border-box; margin: 0; padding: 0; font-family: 'Plus Jakarta Sans', sans-serif; }
    body { background-color: var(--bg); color: var(--text); min-height: 100vh; display: flex; flex-direction: column; overflow-x: hidden; }

    /* SVG Icon base styling */
    .icon { display: inline-flex; align-items: center; justify-content: center; flex-shrink: 0; }
    .icon svg { width: 100%; height: 100%; display: block; }

    /* --- Sticky Modern Header --- */
    header {
      position: sticky;
      top: 0;
      z-index: 1000;
      height: var(--header-height);
      background: rgba(9, 13, 22, 0.88);
      backdrop-filter: blur(16px);
      -webkit-backdrop-filter: blur(16px);
      border-bottom: 1px solid var(--border);
      padding: 0 1.5rem;
      display: flex;
      justify-content: space-between;
      align-items: center;
      box-shadow: 0 4px 20px -2px rgba(0, 0, 0, 0.4);
    }
    .brand { display: flex; align-items: center; gap: 0.75rem; text-decoration: none; cursor: default; }
    .brand-icon {
      width: 36px; height: 36px; border-radius: 10px;
      background: linear-gradient(135deg, #6366F1, #8B5CF6);
      display: flex; align-items: center; justify-content: center;
      color: white; box-shadow: 0 4px 12px var(--primary-glow);
    }
    .brand-title { font-size: 1.1rem; font-weight: 800; letter-spacing: -0.02em; color: #FFFFFF; }
    .brand-title span { color: var(--primary-light); font-weight: 600; font-size: 0.85rem; margin-left: 0.35rem; }

    .user-profile { display: flex; align-items: center; gap: 0.85rem; }
    .user-chip {
      display: flex; align-items: center; gap: 0.6rem;
      background: rgba(255, 255, 255, 0.04);
      border: 1px solid var(--border);
      padding: 0.35rem 0.75rem; border-radius: 9999px;
    }
    .user-avatar {
      width: 26px; height: 26px; border-radius: 50%;
      background: var(--primary); color: white;
      font-size: 0.75rem; font-weight: 700;
      display: flex; align-items: center; justify-content: center;
      text-transform: uppercase;
    }
    .user-name { font-size: 0.85rem; font-weight: 600; color: var(--text); }
    .user-badge {
      background: rgba(99, 102, 241, 0.2); color: #C7D2FE;
      padding: 0.15rem 0.5rem; border-radius: 9999px;
      font-size: 0.7rem; font-weight: 700; text-transform: uppercase;
    }

    button { cursor: pointer; border: none; outline: none; border-radius: 8px; font-weight: 600; transition: all 0.2s cubic-bezier(0.4, 0, 0.2, 1); display: inline-flex; align-items: center; justify-content: center; gap: 0.45rem; }
    .btn-primary { background: var(--primary); color: white; padding: 0.55rem 1.15rem; font-size: 0.88rem; box-shadow: 0 4px 12px var(--primary-glow); }
    .btn-primary:hover { background: var(--primary-hover); transform: translateY(-1px); }
    .btn-secondary { background: rgba(255, 255, 255, 0.06); color: var(--text); border: 1px solid var(--border); padding: 0.5rem 0.95rem; font-size: 0.85rem; }
    .btn-secondary:hover { background: rgba(255, 255, 255, 0.1); border-color: rgba(255,255,255,0.15); }
    .btn-danger { background: var(--danger-subtle); color: #FCA5A5; border: 1px solid rgba(239, 68, 68, 0.3); padding: 0.4rem 0.85rem; font-size: 0.82rem; }
    .btn-danger:hover { background: var(--danger); color: white; }
    .btn-logout { background: rgba(239, 68, 68, 0.12); color: #F87171; border: 1px solid rgba(239, 68, 68, 0.25); padding: 0.45rem 0.9rem; font-size: 0.82rem; }
    .btn-logout:hover { background: var(--danger); color: white; border-color: var(--danger); }

    /* --- Login Section --- */
    .login-container { flex: 1; display: flex; align-items: center; justify-content: center; padding: 2rem 1.5rem; }
    .login-card {
      background: var(--surface); border: 1px solid var(--border);
      border-radius: 20px; padding: 2.75rem 2.25rem; width: 100%; max-width: 420px;
      box-shadow: 0 20px 40px -10px rgba(0,0,0,0.6); position: relative; overflow: hidden;
    }
    .login-card::before {
      content: ''; position: absolute; top: 0; left: 0; right: 0; height: 4px;
      background: linear-gradient(90deg, #6366F1, #8B5CF6);
    }
    .login-card h2 { font-size: 1.5rem; font-weight: 800; margin-bottom: 0.35rem; }
    .login-card p { color: var(--text-muted); font-size: 0.9rem; margin-bottom: 1.75rem; }
    .form-group { margin-bottom: 1.25rem; }
    .form-group label { display: block; margin-bottom: 0.45rem; font-size: 0.85rem; font-weight: 600; color: var(--text-muted); }
    .form-control {
      width: 100%; background: #0B0F19; border: 1px solid var(--border);
      padding: 0.75rem 1rem; border-radius: 10px; color: white; font-size: 0.95rem;
      transition: border-color 0.2s, box-shadow 0.2s;
    }
    .form-control:focus { outline: none; border-color: var(--primary); box-shadow: 0 0 0 3px var(--primary-glow); }

    /* --- Workspace Layout --- */
    .workspace { flex: 1; width: 100%; display: flex; flex-direction: column; min-width: 0; }

    /* --- Sticky Sub-Navigation & Control Bar --- */
    .sticky-nav-container {
      position: sticky;
      top: var(--header-height);
      z-index: 850;
      background: rgba(9, 13, 22, 0.92);
      backdrop-filter: blur(14px);
      -webkit-backdrop-filter: blur(14px);
      border-bottom: 1px solid var(--border);
      box-shadow: 0 10px 25px -5px rgba(0, 0, 0, 0.3);
    }
    .sticky-nav-inner {
      max-width: 1350px; margin: 0 auto; padding: 0.85rem 1.5rem;
      display: flex; flex-direction: column; gap: 0.75rem;
    }

    /* Top Row: Path & Actions */
    .nav-row-main {
      display: flex; justify-content: space-between; align-items: center;
      flex-wrap: wrap; gap: 0.85rem; min-width: 0;
    }
    .path-navigator { display: flex; align-items: center; gap: 0.6rem; min-width: 0; flex: 1; }
    .btn-up {
      padding: 0.45rem 0.75rem; font-size: 0.85rem; background: rgba(255, 255, 255, 0.05);
      border: 1px solid var(--border); border-radius: 8px; color: var(--text); flex-shrink: 0;
    }
    .btn-up:hover:not(:disabled) { background: var(--surface-hover); }
    .btn-up:disabled { opacity: 0.35; cursor: not-allowed; }
    
    .breadcrumbs {
      display: flex; align-items: center; gap: 0.4rem;
      font-size: 0.9rem; overflow-x: auto; white-space: nowrap;
      padding: 0.25rem 0; min-width: 0; scrollbar-width: none;
    }
    .breadcrumbs::-webkit-scrollbar { display: none; }
    .crumb {
      color: var(--primary-light); cursor: pointer; text-decoration: none;
      font-weight: 600; padding: 0.25rem 0.6rem; border-radius: 6px;
      background: rgba(99, 102, 241, 0.1); border: 1px solid rgba(99, 102, 241, 0.2);
      transition: all 0.15s; display: inline-flex; align-items: center; gap: 0.35rem;
    }
    .crumb:hover { background: var(--primary); color: white; }
    .crumb-sep { color: #64748B; font-size: 0.8rem; display: inline-flex; align-items: center; }

    .nav-actions { display: flex; gap: 0.5rem; align-items: center; flex-shrink: 0; }

    /* Bottom Row: Search, Category Filters & View Switcher */
    .nav-row-filter {
      display: flex; justify-content: space-between; align-items: center;
      flex-wrap: wrap; gap: 0.75rem;
    }
    .search-box {
      position: relative; width: 100%; max-width: 320px;
    }
    .search-input {
      width: 100%; background: #0B0F19; border: 1px solid var(--border);
      padding: 0.5rem 2.2rem 0.5rem 2.4rem; border-radius: 8px; color: white;
      font-size: 0.85rem; transition: border-color 0.2s;
    }
    .search-input:focus { outline: none; border-color: var(--primary); box-shadow: 0 0 0 2px var(--primary-glow); }
    .search-icon { position: absolute; left: 0.8rem; top: 50%; transform: translateY(-50%); color: var(--text-muted); display: flex; }
    .search-clear { position: absolute; right: 0.7rem; top: 50%; transform: translateY(-50%); color: var(--text-muted); cursor: pointer; display: none; }

    .category-pills { display: flex; gap: 0.4rem; overflow-x: auto; white-space: nowrap; scrollbar-width: none; }
    .category-pills::-webkit-scrollbar { display: none; }
    .pill {
      background: rgba(255, 255, 255, 0.04); border: 1px solid var(--border);
      color: var(--text-muted); padding: 0.35rem 0.75rem; border-radius: 9999px;
      font-size: 0.78rem; font-weight: 600; cursor: pointer; transition: all 0.15s;
      display: inline-flex; align-items: center; gap: 0.4rem;
    }
    .pill:hover { color: var(--text); background: rgba(255, 255, 255, 0.08); }
    .pill.active { background: var(--primary); color: white; border-color: var(--primary); }

    .view-switcher {
      display: flex; background: #0B0F19; border: 1px solid var(--border);
      border-radius: 8px; padding: 2px; flex-shrink: 0;
    }
    .view-btn {
      padding: 0.35rem 0.7rem; font-size: 0.8rem; border-radius: 6px;
      color: var(--text-muted); background: transparent;
    }
    .view-btn.active { background: var(--surface-hover); color: white; font-weight: 700; }

    /* Content Area */
    .content-area {
      max-width: 1350px; margin: 0 auto; padding: 1.5rem;
      width: 100%; flex: 1; display: flex; flex-direction: column; gap: 1rem;
    }
    .content-stats {
      display: flex; justify-content: space-between; align-items: center;
      font-size: 0.82rem; color: var(--text-muted); font-weight: 500;
    }

    /* --- List / Table View --- */
    .file-table-card {
      background: var(--surface); border: 1px solid var(--border);
      border-radius: 14px; overflow: hidden; width: 100%;
      box-shadow: 0 4px 15px -3px rgba(0, 0, 0, 0.3);
    }
    .table-responsive { width: 100%; overflow-x: auto; -webkit-overflow-scrolling: touch; }
    table { width: 100%; min-width: 720px; border-collapse: collapse; text-align: left; table-layout: fixed; }
    th {
      background: #0E1626; padding: 0.85rem 1.25rem; font-size: 0.78rem;
      text-transform: uppercase; color: var(--text-muted); letter-spacing: 0.06em;
      border-bottom: 1px solid var(--border);
    }
    th.sortable { cursor: pointer; user-select: none; transition: color 0.15s ease; }
    th.sortable:hover { color: var(--primary-light); }
    .sort-indicator { display: inline-block; margin-left: 4px; font-size: 0.72rem; color: var(--primary-light); }
    td { padding: 0.85rem 1.25rem; border-bottom: 1px solid var(--border); font-size: 0.88rem; vertical-align: middle; }
    tr:hover td { background: rgba(255, 255, 255, 0.025); }
    tr.selected td { background: rgba(99, 102, 241, 0.12) !important; }

    col.col-select { width: 44px; }
    col.col-name { width: 40%; }
    col.col-size { width: 14%; }
    col.col-date { width: 22%; }
    col.col-actions { width: 20%; }

    .item-checkbox, .grid-checkbox {
      width: 17px; height: 17px; accent-color: var(--primary);
      cursor: pointer; border-radius: 4px;
    }
    .grid-checkbox-wrapper {
      position: absolute; top: 10px; left: 10px; z-index: 5;
      background: rgba(15, 23, 42, 0.75); backdrop-filter: blur(4px);
      padding: 4px; border-radius: 6px; display: flex; align-items: center; justify-content: center;
      transition: opacity 0.2s ease; opacity: 0;
    }
    .grid-card:hover .grid-checkbox-wrapper, .grid-card.selected .grid-checkbox-wrapper { opacity: 1; }
    .grid-card.selected {
      border-color: var(--primary) !important; background: rgba(99, 102, 241, 0.08) !important;
      box-shadow: 0 0 0 2px rgba(99, 102, 241, 0.4);
    }

    .file-name { display: flex; align-items: center; gap: 0.75rem; font-weight: 600; cursor: pointer; min-width: 0; }
    .file-icon { width: 34px; height: 34px; display: flex; align-items: center; justify-content: center; flex-shrink: 0; border-radius: 6px; }
    .table-thumbnail {
      width: 34px; height: 34px; border-radius: 6px; overflow: hidden;
      background: #0B0F19; border: 1px solid var(--border);
      display: flex; align-items: center; justify-content: center; flex-shrink: 0;
    }
    .table-thumbnail img { width: 100%; height: 100%; object-fit: cover; display: block; }
    .file-name-text { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; min-width: 0; flex: 1; }
    .file-name:hover .file-name-text { color: var(--primary-light); text-decoration: underline; }

    .item-actions { display: inline-flex; gap: 0.35rem; justify-content: flex-end; align-items: center; white-space: nowrap; }
    .btn-action-preview {
      background: rgba(99, 102, 241, 0.15); color: #A5B4FC;
      border: 1px solid rgba(99, 102, 241, 0.3); padding: 0.35rem 0.65rem;
      border-radius: 6px; font-size: 0.8rem;
    }
    .btn-action-preview:hover { background: var(--primary); color: white; }
    .btn-action-icon {
      background: rgba(255, 255, 255, 0.04); color: var(--text);
      border: 1px solid var(--border); padding: 0.4rem 0.6rem; border-radius: 6px; font-size: 0.82rem;
    }
    .btn-action-icon:hover { background: var(--surface-hover); color: white; }
    .btn-action-danger {
      background: var(--danger-subtle); color: #FCA5A5;
      border: 1px solid rgba(239, 68, 68, 0.3); padding: 0.4rem 0.6rem; border-radius: 6px; font-size: 0.82rem;
    }
    .btn-action-danger:hover { background: var(--danger); color: white; }

    /* --- Grid / Gallery View --- */
    .file-grid {
      display: grid;
      grid-template-columns: repeat(auto-fill, minmax(185px, 1fr));
      gap: 1.25rem;
      width: 100%;
    }
    .grid-card {
      background: var(--surface); border: 1px solid var(--border);
      border-radius: 14px; padding: 1rem 0.9rem;
      display: flex; flex-direction: column; align-items: center; text-align: center;
      position: relative; transition: all 0.2s cubic-bezier(0.4, 0, 0.2, 1);
      cursor: pointer; user-select: none;
    }
    .grid-card:hover {
      transform: translateY(-4px); background: var(--surface-card);
      border-color: rgba(99, 102, 241, 0.4);
      box-shadow: 0 12px 28px -6px rgba(0, 0, 0, 0.5);
    }
    .grid-preview-box {
      width: 100%; height: 125px; margin-bottom: 0.85rem;
      border-radius: 10px; overflow: hidden;
      background: #0B0F19; border: 1px solid var(--border);
      display: flex; align-items: center; justify-content: center;
      position: relative;
    }
    .grid-preview-box svg { filter: drop-shadow(0 4px 8px rgba(0,0,0,0.35)); }
    .grid-thumbnail-img {
      width: 100%; height: 100%; object-fit: cover;
      display: block; transition: transform 0.25s ease;
    }
    .grid-card:hover .grid-thumbnail-img {
      transform: scale(1.06);
    }
    .grid-title {
      font-weight: 600; font-size: 0.88rem; width: 100%;
      overflow: hidden; text-overflow: ellipsis; white-space: nowrap;
      color: var(--text); margin-bottom: 0.25rem;
    }
    .grid-meta { font-size: 0.75rem; color: var(--text-muted); margin-bottom: 0.85rem; }
    .grid-actions {
      display: flex; gap: 0.35rem; width: 100%; justify-content: center;
      opacity: 0.85; transition: opacity 0.2s;
    }
    .grid-card:hover .grid-actions { opacity: 1; }

    .empty-state { padding: 4rem 2rem; text-align: center; color: var(--text-muted); font-size: 0.95rem; }

    /* --- Drag & Drop Fullscreen Overlay --- */
    .drop-zone-overlay {
      position: fixed; inset: 0; background: rgba(9, 13, 22, 0.92);
      backdrop-filter: blur(12px); border: 3px dashed var(--primary);
      z-index: 2500; display: none; flex-direction: column;
      align-items: center; justify-content: center; gap: 1rem; pointer-events: none;
    }
    .drop-zone-icon {
      width: 72px; height: 72px; color: var(--primary);
      animation: bounce 1.2s infinite alternate ease-in-out;
    }
    @keyframes bounce { from { transform: translateY(-8px); } to { transform: translateY(8px); } }
    .drop-zone-text { font-size: 1.5rem; font-weight: 800; color: #FFFFFF; }
    .drop-zone-sub { font-size: 0.95rem; color: var(--primary-light); }

    /* --- In-Browser File Preview Modal --- */
    .preview-modal-overlay {
      position: fixed; inset: 0; background: rgba(9, 13, 22, 0.9);
      backdrop-filter: blur(12px); display: none; align-items: center;
      justify-content: center; z-index: 3000; padding: 1.5rem;
    }
    .preview-modal-content {
      background: var(--surface); border: 1px solid var(--border);
      border-radius: 18px; width: 100%; max-width: 1100px; height: 90vh; max-height: 860px;
      display: flex; flex-direction: column; box-shadow: 0 25px 50px -12px rgba(0,0,0,0.7);
      overflow: hidden; animation: modalFadeIn 0.2s ease-out;
    }
    @keyframes modalFadeIn { from { opacity: 0; transform: scale(0.97); } to { opacity: 1; transform: scale(1); } }

    .preview-header {
      display: flex; justify-content: space-between; align-items: center;
      padding: 1rem 1.5rem; background: #0E1626; border-bottom: 1px solid var(--border); gap: 1rem;
    }
    .preview-header-left { display: flex; align-items: center; gap: 0.85rem; min-width: 0; flex: 1; }
    .preview-header-icon { width: 32px; height: 32px; display: flex; align-items: center; justify-content: center; flex-shrink: 0; }
    .preview-title-box { min-width: 0; flex: 1; }
    .preview-filename { font-weight: 700; font-size: 1.05rem; color: #FFFFFF; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
    .preview-meta { font-size: 0.78rem; color: var(--text-muted); margin-top: 0.2rem; }
    .preview-header-actions { display: flex; align-items: center; gap: 0.5rem; flex-shrink: 0; }

    .preview-body { flex: 1; background: #070B12; display: flex; align-items: center; justify-content: center; overflow: auto; position: relative; padding: 1.25rem; }
    .preview-img { max-width: 100%; max-height: 100%; object-fit: contain; border-radius: 8px; box-shadow: 0 4px 25px rgba(0,0,0,0.6); }
    .preview-video { max-width: 100%; max-height: 100%; border-radius: 10px; background: #000; box-shadow: 0 4px 25px rgba(0,0,0,0.6); outline: none; }
    .preview-iframe { width: 100%; height: 100%; border: none; border-radius: 10px; background: #FFFFFF; }
    .preview-code-box {
      width: 100%; height: 100%; background: #0A0E17; border-radius: 10px;
      border: 1px solid var(--border); overflow: auto; padding: 1.25rem;
      font-family: 'JetBrains Mono', monospace; font-size: 0.88rem; line-height: 1.65;
      color: #E2E8F0; white-space: pre-wrap; word-break: break-all; margin: 0;
    }
    .preview-audio-card {
      display: flex; flex-direction: column; align-items: center; gap: 1.25rem;
      padding: 2.5rem 2rem; background: var(--surface); border-radius: 18px;
      border: 1px solid var(--border); width: 90%; max-width: 480px;
      box-shadow: 0 10px 30px rgba(0,0,0,0.5);
    }
    .preview-audio-disc {
      width: 100px; height: 100px; border-radius: 50%;
      background: radial-gradient(circle, #1F2937 25%, #111827 26%, #1F2937 50%, #111827 51%, #374151 75%, #111827 76%);
      border: 3px solid #4B5563; box-shadow: 0 8px 24px rgba(0,0,0,0.6);
      display: flex; align-items: center; justify-content: center;
      color: #6366F1; animation: spin 8s linear infinite;
    }
    @keyframes spin { 100% { transform: rotate(360deg); } }
    .preview-audio-title { font-weight: 700; font-size: 1.1rem; text-align: center; word-break: break-all; color: #FFFFFF; }
    .preview-audio-size { font-size: 0.82rem; color: var(--text-muted); }

    .preview-unsupported { display: flex; flex-direction: column; align-items: center; gap: 0.75rem; text-align: center; color: var(--text-muted); padding: 2rem; }

    /* Preview Navigation Buttons */
    .preview-nav-btn {
      position: absolute; top: 50%; transform: translateY(-50%);
      width: 44px; height: 44px; border-radius: 50%;
      background: rgba(15, 23, 42, 0.85); backdrop-filter: blur(8px);
      border: 1px solid rgba(255, 255, 255, 0.15); color: white;
      display: none; align-items: center; justify-content: center;
      cursor: pointer; transition: all 0.2s ease; z-index: 20;
    }
    .preview-nav-btn:hover { background: var(--primary); transform: translateY(-50%) scale(1.1); }
    .preview-nav-prev { left: 1.25rem; }
    .preview-nav-next { right: 1.25rem; }
    .preview-nav-btn:disabled { opacity: 0.2; cursor: not-allowed; transform: translateY(-50%); }

    /* In-Browser Text/Code Editor */
    .preview-editor-textarea {
      width: 100%; height: 100%; min-height: 480px; box-sizing: border-box;
      background: #090D16; color: #F1F5F9;
      border: 1px solid var(--border); border-radius: 10px;
      padding: 1.25rem; font-family: 'JetBrains Mono', Consolas, Monaco, monospace;
      font-size: 0.88rem; line-height: 1.6; resize: none; outline: none;
    }
    .preview-editor-textarea:focus { border-color: var(--primary); }

    /* Floating Selection Action Bar */
    .selection-bar {
      position: fixed; bottom: 2rem; left: 50%; transform: translateX(-50%) translateY(120px);
      background: rgba(15, 23, 42, 0.96); backdrop-filter: blur(16px);
      border: 1px solid rgba(99, 102, 241, 0.4);
      box-shadow: 0 20px 40px -4px rgba(0, 0, 0, 0.7), 0 0 0 1px rgba(255, 255, 255, 0.08);
      border-radius: 50px; padding: 0.65rem 1.4rem;
      display: flex; align-items: center; gap: 0.85rem;
      z-index: 1500; transition: transform 0.3s cubic-bezier(0.34, 1.56, 0.64, 1), opacity 0.3s ease;
      opacity: 0; pointer-events: none;
    }
    .selection-bar.active {
      transform: translateX(-50%) translateY(0);
      opacity: 1; pointer-events: all;
    }
    .selection-count { font-weight: 700; color: white; font-size: 0.88rem; white-space: nowrap; margin-right: 0.3rem; }

    /* Real-Time Upload Progress Card */
    .upload-progress-card {
      position: fixed; bottom: 2rem; right: 2rem;
      width: 320px; background: rgba(15, 23, 42, 0.96); backdrop-filter: blur(16px);
      border: 1px solid var(--border); border-radius: 14px;
      box-shadow: 0 20px 40px -5px rgba(0, 0, 0, 0.7);
      padding: 1rem 1.15rem; z-index: 2000;
      display: none; flex-direction: column; gap: 0.6rem;
      animation: modalFadeIn 0.25s ease-out;
    }
    .upload-progress-card.active { display: flex; }
    .upload-card-header { display: flex; justify-content: space-between; align-items: center; font-size: 0.85rem; font-weight: 700; color: white; }
    .upload-card-filename { font-size: 0.8rem; color: var(--text-muted); overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
    .upload-bar-bg { width: 100%; height: 6px; background: rgba(255,255,255,0.08); border-radius: 3px; overflow: hidden; }
    .upload-bar-fill { height: 100%; width: 0%; background: linear-gradient(90deg, var(--primary), #818CF8); transition: width 0.15s ease; border-radius: 3px; }
    .upload-card-info { font-size: 0.75rem; color: var(--text-muted); display: flex; justify-content: space-between; }

    /* Dialog Prompt Modal */
    .modal-overlay { position: fixed; inset: 0; background: rgba(0,0,0,0.75); display: none; align-items: center; justify-content: center; z-index: 3100; padding: 1.5rem; }
    .modal { background: var(--surface); border: 1px solid var(--border); border-radius: 18px; padding: 2rem; width: 100%; max-width: 420px; box-shadow: 0 20px 30px -5px rgba(0,0,0,0.6); }
    .modal h3 { margin-bottom: 1rem; font-size: 1.15rem; font-weight: 700; }
    .modal-buttons { display: flex; justify-content: flex-end; gap: 0.75rem; margin-top: 1.5rem; }

    /* Toast Notification */
    .toast {
      position: fixed; bottom: 24px; right: 24px; background: #1E293B; color: white;
      padding: 0.85rem 1.5rem; border-radius: 10px; border: 1px solid var(--border);
      box-shadow: 0 10px 25px rgba(0,0,0,0.5); display: none; z-index: 4000;
      font-size: 0.9rem; font-weight: 600;
    }
    .toast.success { background: #064E3B; border-color: #059669; }
    .toast.error { background: #7F1D1D; border-color: #DC2626; }
    .toast.info { background: #1E1B4B; border-color: #6366F1; }
  </style>
</head>
<body>

  <!-- Sticky Top Header -->
  <header>
    <div class="brand">
      <div class="brand-icon">
        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect width="20" height="8" x="2" y="2" rx="2" ry="2"/><rect width="20" height="8" x="2" y="14" rx="2" ry="2"/><line x1="6" y1="6" x2="6.01" y2="6"/><line x1="6" y1="18" x2="6.01" y2="18"/></svg>
      </div>
      <div class="brand-title">Local Server<span>File Manager</span></div>
    </div>
    <div id="user-bar" class="user-profile" style="display:none;">
      <div class="user-chip">
        <div id="user-avatar" class="user-avatar">U</div>
        <span id="user-display" class="user-name">User</span>
        <span id="role-badge" class="user-badge">User</span>
      </div>
      <button class="btn-logout" title="Exit / Logout" onclick="logout()">
        <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><polyline points="16 17 21 12 16 7"/><line x1="21" y1="12" x2="9" y2="12"/></svg>
        Logout
      </button>
    </div>
  </header>

  <!-- Login Form Screen -->
  <div id="login-section" class="login-container">
    <div class="login-card">
      <h2>Welcome Back</h2>
      <p>Sign in to manage your local storage files</p>
      <form onsubmit="handleLogin(event)">
        <div class="form-group">
          <label>Username</label>
          <input id="login-username" class="form-control" type="text" placeholder="e.g. admin" required>
        </div>
        <div class="form-group">
          <label>Password</label>
          <input id="login-password" class="form-control" type="password" placeholder="Password" required>
        </div>
        <button type="submit" class="btn-primary" style="width:100%; margin-top: 0.5rem; padding: 0.75rem;">Sign In</button>
      </form>
    </div>
  </div>

  <!-- Workspace Section -->
  <div id="workspace-section" class="workspace" style="display:none;">
    
    <!-- Sticky Control Panel -->
    <div class="sticky-nav-container">
      <div class="sticky-nav-inner">
        <!-- Row 1: Up, Breadcrumbs & Actions -->
        <div class="nav-row-main">
          <div class="path-navigator">
            <button id="btn-up-level" class="btn-up" title="Up One Level" onclick="goUpOneLevel()">
              <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="m18 15-6-6-6 6"/></svg>
              Up
            </button>
            <div id="breadcrumbs" class="breadcrumbs">
              <span>Loading...</span>
            </div>
          </div>
          <div class="nav-actions">
            <input type="file" id="file-input" style="display:none" multiple onchange="uploadSelectedFiles(event)">
            <button class="btn-secondary" onclick="loadFiles(currentPath)">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12a9 9 0 0 0-9-9 9.75 9.75 0 0 0-6.74 2.74L3 8"/><path d="M3 3v5h5"/><path d="M3 12a9 9 0 0 0 9 9 9.75 9.75 0 0 0 6.74-2.74L21 16"/><path d="M16 16h5v5"/></svg>
              Refresh
            </button>
            <button class="btn-secondary" onclick="openMkdirModal()">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 20a2 2 0 0 0 2-2V8a2 2 0 0 0-2-2h-7.9a2 2 0 0 1-1.69-.9L9.6 3.9A2 2 0 0 0 8 3H4a2 2 0 0 0-2 2v13a2 2 0 0 0 2 2Z"/><line x1="12" y1="10" x2="12" y2="16"/><line x1="9" y1="13" x2="15" y2="13"/></svg>
              New Folder
            </button>
            <button class="btn-primary" onclick="document.getElementById('file-input').click()">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="17 8 12 3 7 8"/><line x1="12" y1="3" x2="12" y2="15"/></svg>
              Upload
            </button>
          </div>
        </div>

        <!-- Row 2: Search, Category Filters & View Switcher -->
        <div class="nav-row-filter">
          <div class="search-box">
            <span class="search-icon">
              <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="8"/><line x1="21" y1="21" x2="16.65" y2="16.65"/></svg>
            </span>
            <input id="search-input" class="search-input" type="text" placeholder="Search files in folder..." oninput="handleSearch(event)">
            <span id="search-clear" class="search-clear" onclick="clearSearch()">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>
            </span>
          </div>

          <div class="category-pills" id="category-pills">
            <!-- Dynamically populated with SVG icons -->
          </div>

          <div class="view-switcher">
            <button id="view-list-btn" class="view-btn active" title="List View" onclick="setViewMode('list')">
              <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="8" y1="6" x2="21" y2="6"/><line x1="8" y1="12" x2="21" y2="12"/><line x1="8" y1="18" x2="21" y2="18"/><line x1="3" y1="6" x2="3.01" y2="6"/><line x1="3" y1="12" x2="3.01" y2="12"/><line x1="3" y1="18" x2="3.01" y2="18"/></svg>
              List
            </button>
            <button id="view-grid-btn" class="view-btn" title="Grid View" onclick="setViewMode('grid')">
              <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect width="7" height="7" x="3" y="3" rx="1"/><rect width="7" height="7" x="14" y="3" rx="1"/><rect width="7" height="7" x="14" y="14" rx="1"/><rect width="7" height="7" x="3" y="14" rx="1"/></svg>
              Grid
            </button>
          </div>
        </div>
      </div>
    </div>

    <!-- Main Content Area -->
    <div class="content-area">
      <div class="content-stats">
        <span id="stat-info">Loading items...</span>
        <span style="font-size:0.78rem; opacity:0.8; display:inline-flex; align-items:center; gap:0.35rem;">
          <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="10"/><line x1="12" y1="16" x2="12" y2="12"/><line x1="12" y1="8" x2="12.01" y2="8"/></svg>
          Drag & drop files anywhere to upload
        </span>
      </div>

      <!-- Table View Card -->
      <div id="file-table-card" class="file-table-card">
        <div class="table-responsive">
          <table>
            <colgroup>
              <col class="col-select">
              <col class="col-name">
              <col class="col-size">
              <col class="col-date">
              <col class="col-actions">
            </colgroup>
            <thead>
              <tr>
                <th style="text-align:center;"><input type="checkbox" id="select-all-cb" class="item-checkbox" onchange="toggleSelectAll(this.checked)" title="Select All"></th>
                <th class="sortable" onclick="handleSort('name')">Name <span id="sort-icon-name" class="sort-indicator">▲</span></th>
                <th class="sortable" onclick="handleSort('size')">Size <span id="sort-icon-size" class="sort-indicator"></span></th>
                <th class="sortable" onclick="handleSort('modified')">Modified <span id="sort-icon-modified" class="sort-indicator"></span></th>
                <th style="text-align:right;">Actions</th>
              </tr>
            </thead>
            <tbody id="file-tbody">
              <!-- Dynamically populated via JS -->
            </tbody>
          </table>
        </div>
      </div>

      <!-- Grid View Container -->
      <div id="file-grid-container" class="file-grid" style="display:none;">
        <!-- Dynamically populated via JS -->
      </div>
    </div>
  </div>

  <!-- Drag & Drop Fullscreen Drop Overlay -->
  <div id="drop-overlay" class="drop-zone-overlay">
    <div class="drop-zone-icon">
      <svg width="72" height="72" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M4 14.899A7 7 0 1 1 15.71 8h1.79a4.5 4.5 0 0 1 2.5 8.242"/><path d="M12 12v9"/><path d="m16 16-4-4-4 4"/></svg>
    </div>
    <div class="drop-zone-text">Drop Files to Upload</div>
    <div class="drop-zone-sub">Files will be uploaded directly to current directory</div>
  </div>

  <!-- In-Browser Preview Modal -->
  <div id="preview-modal" class="preview-modal-overlay">
    <div class="preview-modal-content">
      <div class="preview-header">
        <div class="preview-header-left">
          <div id="preview-icon" class="preview-header-icon"></div>
          <div class="preview-title-box">
            <div id="preview-title" class="preview-filename">filename.ext</div>
            <div id="preview-meta" class="preview-meta">0 B • Modified Date</div>
          </div>
        </div>
        <div class="preview-header-actions">
          <button id="preview-edit-btn" class="btn-secondary" style="display:none; padding:0.45rem 0.85rem;" onclick="toggleEditMode()">
            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17 3a2.85 2.83 0 1 1 4 4L7.5 20.5 2 22l1.5-5.5Z"/></svg>
            Edit
          </button>
          <button id="preview-save-btn" class="btn-primary" style="display:none; padding:0.45rem 0.85rem;" onclick="saveEditedText()">
            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M19 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11l5 5v11a2 2 0 0 1-2 2z"/><polyline points="17 21 17 13 7 13 7 21"/><polyline points="7 3 7 8 15 8"/></svg>
            Save
          </button>
          <button id="preview-copy-btn" class="btn-secondary" style="display:none; padding:0.45rem 0.85rem;" onclick="copyPreviewText()">
            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect width="14" height="14" x="8" y="8" rx="2" ry="2"/><path d="M4 16c-1.1 0-2-.9-2-2V4c0-1.1.9-2 2-2h10c1.1 0 2 .9 2 2"/></svg>
            Copy
          </button>
          <button id="preview-tab-btn" class="btn-secondary" style="padding:0.45rem 0.85rem;" onclick="openPreviewInTab()">
            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"/><polyline points="15 3 21 3 21 9"/><line x1="10" y1="14" x2="21" y2="3"/></svg>
            New Tab
          </button>
          <button id="preview-download-btn" class="btn-primary" style="padding:0.45rem 0.85rem;" onclick="downloadCurrentPreview()">
            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" y1="15" x2="12" y2="3"/></svg>
            Download
          </button>
          <button class="btn-secondary" style="padding:0.45rem 0.75rem;" onclick="closePreviewModal()">
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>
          </button>
        </div>
      </div>
      <div id="preview-body" class="preview-body">
        <!-- Dynamically injected preview media/code -->
      </div>
      <!-- Prev & Next navigation buttons -->
      <button id="preview-prev-btn" class="preview-nav-btn preview-nav-prev" onclick="navigatePreview(-1)" title="Previous File (Left Arrow)">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><polyline points="15 18 9 12 15 6"/></svg>
      </button>
      <button id="preview-next-btn" class="preview-nav-btn preview-nav-next" onclick="navigatePreview(1)" title="Next File (Right Arrow)">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><polyline points="9 18 15 12 9 6"/></svg>
      </button>
    </div>
  </div>

  <!-- Floating Selection Action Bar -->
  <div id="selection-bar" class="selection-bar">
    <span id="selection-count" class="selection-count">0 items selected</span>
    <button class="btn-secondary" style="padding:0.35rem 0.8rem; font-size:0.8rem;" onclick="clearSelection()">Deselect</button>
    <button class="btn-secondary" style="padding:0.35rem 0.8rem; font-size:0.8rem; display:inline-flex; align-items:center; gap:0.4rem;" onclick="downloadSelectedFiles()">
      <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" y1="15" x2="12" y2="3"/></svg>
      Download
    </button>
    <button class="btn-action-danger" style="padding:0.35rem 0.8rem; font-size:0.8rem; display:inline-flex; align-items:center; gap:0.4rem;" onclick="deleteSelectedFiles()">
      <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 6h18"/><path d="M19 6v14c0 1-1 2-2 2H7c-1 0-2-1-2-2V6"/><path d="M8 6V4c0-1 1-2 2-2h4c1 0 2 1 2 2v2"/></svg>
      Delete
    </button>
  </div>

  <!-- Real-Time Upload Progress Card -->
  <div id="upload-progress-card" class="upload-progress-card">
    <div class="upload-card-header">
      <span id="upload-card-title">Uploading...</span>
      <span id="upload-card-pct">0%</span>
    </div>
    <div id="upload-card-filename" class="upload-card-filename">filename.ext</div>
    <div class="upload-bar-bg">
      <div id="upload-bar-fill" class="upload-bar-fill"></div>
    </div>
    <div class="upload-card-info">
      <span id="upload-bytes">0 / 0 MB</span>
      <span id="upload-queue-count">1 of 1</span>
    </div>
  </div>

  <!-- Dialog Prompt Modal -->
  <div id="prompt-modal" class="modal-overlay">
    <div class="modal">
      <h3 id="modal-title">Prompt</h3>
      <div class="form-group">
        <input id="modal-input" class="form-control" type="text">
      </div>
      <div class="modal-buttons">
        <button class="btn-secondary" onclick="closeModal()">Cancel</button>
        <button id="modal-confirm-btn" class="btn-primary">Confirm</button>
      </div>
    </div>
  </div>

  <div id="toast" class="toast"></div>

  <script>
    // --- Vector SVG Icon Library ---
    const SVG_ICONS = {
      folder: (size = 18) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="#F59E0B" fill-opacity="0.2" stroke="#F59E0B" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 20a2 2 0 0 0 2-2V8a2 2 0 0 0-2-2h-7.9a2 2 0 0 1-1.69-.9L9.6 3.9A2 2 0 0 0 8 3H4a2 2 0 0 0-2 2v13a2 2 0 0 0 2 2Z"/></svg>`,
      image: (size = 18) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="#8B5CF6" fill-opacity="0.15" stroke="#8B5CF6" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect width="18" height="18" x="3" y="3" rx="2" ry="2"/><circle cx="9" cy="9" r="2"/><path d="m21 15-3.086-3.086a2 2 0 0 0-2.828 0L6 21"/></svg>`,
      video: (size = 18) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="#F43F5E" fill-opacity="0.15" stroke="#F43F5E" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect width="20" height="15" x="2" y="4" rx="2"/><polygon points="10 8 16 12 10 16 10 8" fill="#F43F5E"/></svg>`,
      audio: (size = 18) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="#10B981" fill-opacity="0.15" stroke="#10B981" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 18V5l12-2v13"/><circle cx="6" cy="18" r="3"/><circle cx="18" cy="16" r="3"/></svg>`,
      pdf: (size = 18) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="#EF4444" fill-opacity="0.15" stroke="#EF4444" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><path d="M9 15h6"/><path d="M9 11h6"/></svg>`,
      code: (size = 18) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="#06B6D4" fill-opacity="0.15" stroke="#06B6D4" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="16 18 22 12 16 6"/><polyline points="8 6 2 12 8 18"/></svg>`,
      archive: (size = 18) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="#D97706" fill-opacity="0.15" stroke="#D97706" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"/><polyline points="3.27 6.96 12 12.01 20.73 6.96"/><line x1="12" y1="22.08" x2="12" y2="12"/></svg>`,
      file: (size = 18) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="#64748B" fill-opacity="0.15" stroke="#94A3B8" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg>`,
      layers: (size = 15) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="12 2 2 7 12 12 22 7 12 2"/><polyline points="2 17 12 22 22 17"/><polyline points="2 12 12 17 22 12"/></svg>`,
      home: (size = 14) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="m3 9 9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><polyline points="9 22 9 12 15 12 15 22"/></svg>`,
      chevronRight: (size = 13) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><polyline points="9 18 15 12 9 6"/></svg>`,
      eye: (size = 14) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M2 12s3-7 10-7 10 7 10 7-3 7-10 7-10-7-10-7Z"/><circle cx="12" cy="12" r="3"/></svg>`,
      download: (size = 14) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" y1="15" x2="12" y2="3"/></svg>`,
      edit: (size = 14) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17 3a2.85 2.83 0 1 1 4 4L7.5 20.5 2 22l1.5-5.5Z"/></svg>`,
      trash: (size = 14) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 6h18"/><path d="M19 6v14c0 1-1 2-2 2H7c-1 0-2-1-2-2V6"/><path d="M8 6V4c0-1 1-2 2-2h4c1 0 2 1 2 2v2"/><line x1="10" y1="11" x2="10" y2="17"/><line x1="14" y1="11" x2="14" y2="17"/></svg>`
    };

    function getFileSvg(name, isDirectory, size = 20) {
      if (isDirectory) return SVG_ICONS.folder(size);
      const ext = name.split('.').pop().toLowerCase();
      if (['jpg','jpeg','png','gif','webp','svg','bmp','ico'].includes(ext)) return SVG_ICONS.image(size);
      if (['mp4','webm','ogg','ogv','mov','mkv','avi'].includes(ext)) return SVG_ICONS.video(size);
      if (['mp3','wav','ogg','oga','opus','m4a','aac','flac'].includes(ext)) return SVG_ICONS.audio(size);
      if (ext === 'pdf') return SVG_ICONS.pdf(size);
      if (['dart','js','ts','py','java','html','css','json','xml','sql','sh','yaml','yml','c','cpp','h'].includes(ext)) return SVG_ICONS.code(size);
      if (['zip','tar','gz','rar','7z'].includes(ext)) return SVG_ICONS.archive(size);
      return SVG_ICONS.file(size);
    }

    let token = localStorage.getItem('ftp_token');
    let currentUser = null;
    let currentPath = '';
    let parentPath = '';
    let allItems = [];
    let currentFilteredItems = [];
    let activeFilter = 'all';
    let searchQuery = '';
    let viewMode = localStorage.getItem('fm_view_mode') || 'list';
    let currentPreviewFile = null;
    let currentPreviewText = '';
    let isEditingText = false;

    // Sorting state
    let sortColumn = 'name';
    let sortAsc = true;

    // Multi-Selection state
    const selectedPaths = new Set();

    window.addEventListener('load', () => {
      renderCategoryPills();
      setViewMode(viewMode);
      if (token) {
        checkAuth();
      } else {
        showLogin();
      }
      setupDragAndDrop();
    });

    function renderCategoryPills() {
      const container = document.getElementById('category-pills');
      container.innerHTML = `
        <div class="pill active" data-cat="all" onclick="setCategoryFilter('all')">${SVG_ICONS.layers(14)} All Files</div>
        <div class="pill" data-cat="folder" onclick="setCategoryFilter('folder')">${SVG_ICONS.folder(14)} Folders</div>
        <div class="pill" data-cat="image" onclick="setCategoryFilter('image')">${SVG_ICONS.image(14)} Images</div>
        <div class="pill" data-cat="video" onclick="setCategoryFilter('video')">${SVG_ICONS.video(14)} Videos</div>
        <div class="pill" data-cat="pdf" onclick="setCategoryFilter('pdf')">${SVG_ICONS.pdf(14)} PDFs</div>
        <div class="pill" data-cat="text" onclick="setCategoryFilter('text')">${SVG_ICONS.code(14)} Code & Docs</div>
        <div class="pill" data-cat="audio" onclick="setCategoryFilter('audio')">${SVG_ICONS.audio(14)} Audio</div>
      `;
    }

    // Keyboard shortcuts & navigation
    window.addEventListener('keydown', (e) => {
      const activeTag = document.activeElement ? document.activeElement.tagName.toLowerCase() : '';
      const isInput = activeTag === 'input' || activeTag === 'textarea';

      if (e.key === 'Escape') {
        closePreviewModal();
        closeModal();
      } else if (!isInput && document.getElementById('preview-modal').style.display === 'flex') {
        if (e.key === 'ArrowLeft') {
          navigatePreview(-1);
        } else if (e.key === 'ArrowRight') {
          navigatePreview(1);
        }
      }
    });

    const previewModalEl = document.getElementById('preview-modal');
    if (previewModalEl) {
      previewModalEl.addEventListener('click', (e) => {
        if (e.target.id === 'preview-modal') {
          closePreviewModal();
        }
      });
    }

    async function checkAuth() {
      try {
        const res = await fetch('/api/me', { headers: { 'Authorization': `Bearer ${token}` } });
        if (res.ok) {
          const data = await res.json();
          currentUser = data.user;
          showWorkspace();
          loadFiles('');
        } else {
          showLogin();
        }
      } catch (e) {
        showLogin();
      }
    }

    async function handleLogin(e) {
      e.preventDefault();
      const u = document.getElementById('login-username').value;
      const p = document.getElementById('login-password').value;

      try {
        const res = await fetch('/api/login', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ username: u, password: p })
        });
        const data = await res.json();
        if (data.success) {
          token = data.token;
          localStorage.setItem('ftp_token', token);
          currentUser = data.user;
          showToast('Login successful', 'success');
          showWorkspace();
          loadFiles('');
        } else {
          showToast(data.error || 'Login failed', 'error');
        }
      } catch (err) {
        showToast('Server connection error', 'error');
      }
    }

    async function logout() {
      try {
        await fetch('/api/logout', {
          method: 'POST',
          headers: { 'Authorization': `Bearer ${token}` }
        });
      } catch (_) {}
      token = null;
      localStorage.removeItem('ftp_token');
      showLogin();
      showToast('Logged out successfully', 'info');
    }

    function showLogin() {
      document.getElementById('login-section').style.display = 'flex';
      document.getElementById('workspace-section').style.display = 'none';
      document.getElementById('user-bar').style.display = 'none';
    }

    function showWorkspace() {
      document.getElementById('login-section').style.display = 'none';
      document.getElementById('workspace-section').style.display = 'flex';
      document.getElementById('user-bar').style.display = 'flex';
      document.getElementById('user-display').innerText = currentUser.username;
      document.getElementById('user-avatar').innerText = (currentUser.username || 'U')[0].toUpperCase();
    }

    async function loadFiles(path) {
      selectedPaths.clear();
      updateSelectionUI();
      try {
        const res = await fetch(`/api/files?path=${encodeURIComponent(path)}`, {
          headers: { 'Authorization': `Bearer ${token}` }
        });
        if (!res.ok) {
          showToast('Failed to load files', 'error');
          return;
        }
        const data = await res.json();
        currentPath = data.path;
        parentPath = data.path.includes('/') ? data.path.substring(0, data.path.lastIndexOf('/')) : '';
        if (data.path.includes('\\')) {
          parentPath = data.path.substring(0, data.path.lastIndexOf('\\'));
        }
        allItems = data.items || [];
        
        document.getElementById('btn-up-level').disabled = !data.canGoUp;
        renderBreadcrumbs(data.path, data.root);
        applyFilterAndRender();
      } catch (e) {
        showToast('Error loading directory', 'error');
      }
    }

    function goUpOneLevel() {
      if (parentPath) {
        loadFiles(parentPath);
      }
    }

    function renderBreadcrumbs(path, root) {
      const el = document.getElementById('breadcrumbs');
      el.innerHTML = '';

      const parts = path.split(/[\/\\]/).filter(Boolean);
      let cumulative = '';
      
      const homeSpan = document.createElement('span');
      homeSpan.className = 'crumb';
      homeSpan.innerHTML = `${SVG_ICONS.home(14)} Root`;
      homeSpan.onclick = () => loadFiles('');
      el.appendChild(homeSpan);

      parts.forEach((p, idx) => {
        cumulative += '/' + p;
        if (cumulative.length >= root.length) {
          const sep = document.createElement('span');
          sep.className = 'crumb-sep';
          sep.innerHTML = SVG_ICONS.chevronRight(13);
          el.appendChild(sep);

          const link = document.createElement('span');
          link.className = 'crumb';
          link.innerText = p;
          const target = cumulative;
          link.onclick = () => loadFiles(target);
          el.appendChild(link);
        }
      });
    }

    function setViewMode(mode) {
      viewMode = mode;
      localStorage.setItem('fm_view_mode', mode);
      document.getElementById('view-list-btn').classList.toggle('active', mode === 'list');
      document.getElementById('view-grid-btn').classList.toggle('active', mode === 'grid');
      
      document.getElementById('file-table-card').style.display = mode === 'list' ? 'block' : 'none';
      document.getElementById('file-grid-container').style.display = mode === 'grid' ? 'grid' : 'none';
      applyFilterAndRender();
    }

    function setCategoryFilter(cat) {
      activeFilter = cat;
      document.querySelectorAll('.pill').forEach(p => {
        p.classList.toggle('active', p.dataset.cat === cat);
      });
      applyFilterAndRender();
    }

    function handleSearch(e) {
      searchQuery = (e.target.value || '').trim().toLowerCase();
      document.getElementById('search-clear').style.display = searchQuery ? 'block' : 'none';
      applyFilterAndRender();
    }

    function clearSearch() {
      searchQuery = '';
      const inp = document.getElementById('search-input');
      inp.value = '';
      document.getElementById('search-clear').style.display = 'none';
      applyFilterAndRender();
    }

    function handleSort(col) {
      if (sortColumn === col) {
        sortAsc = !sortAsc;
      } else {
        sortColumn = col;
        sortAsc = true;
      }
      applyFilterAndRender();
    }

    function applyFilterAndRender() {
      let filtered = allItems.slice();

      // Category filter
      if (activeFilter !== 'all') {
        filtered = filtered.filter(item => {
          if (activeFilter === 'folder') return item.isDirectory;
          if (item.isDirectory) return false;
          return getFileType(item.name) === activeFilter;
        });
      }

      // Search query filter
      if (searchQuery) {
        filtered = filtered.filter(item => item.name.toLowerCase().includes(searchQuery));
      }

      // Column Sort (Folders first, then by field)
      filtered.sort((a, b) => {
        if (a.isDirectory && !b.isDirectory) return -1;
        if (!a.isDirectory && b.isDirectory) return 1;

        let valA, valB;
        if (sortColumn === 'name') {
          valA = a.name.toLowerCase();
          valB = b.name.toLowerCase();
        } else if (sortColumn === 'size') {
          valA = a.size || 0;
          valB = b.size || 0;
        } else if (sortColumn === 'modified') {
          valA = new Date(a.modified).getTime() || 0;
          valB = new Date(b.modified).getTime() || 0;
        }

        if (valA < valB) return sortAsc ? -1 : 1;
        if (valA > valB) return sortAsc ? 1 : -1;
        return 0;
      });

      currentFilteredItems = filtered;

      // Update sort indicators
      const nameInd = document.getElementById('sort-icon-name');
      const sizeInd = document.getElementById('sort-icon-size');
      const dateInd = document.getElementById('sort-icon-modified');
      if (nameInd) nameInd.innerText = sortColumn === 'name' ? (sortAsc ? '▲' : '▼') : '';
      if (sizeInd) sizeInd.innerText = sortColumn === 'size' ? (sortAsc ? '▲' : '▼') : '';
      if (dateInd) dateInd.innerText = sortColumn === 'modified' ? (sortAsc ? '▲' : '▼') : '';

      // Update stat text
      const statEl = document.getElementById('stat-info');
      statEl.innerText = `${filtered.length} ${filtered.length === 1 ? 'item' : 'items'} displayed (${allItems.length} total)`;

      if (viewMode === 'list') {
        renderTableView(filtered);
      } else {
        renderGridView(filtered);
      }
      updateSelectionUI();
    }

    function renderTableView(items) {
      const tbody = document.getElementById('file-tbody');
      tbody.innerHTML = '';

      if (items.length === 0) {
        tbody.innerHTML = '<tr><td colspan="5" class="empty-state">No files or folders matching current view</td></tr>';
        return;
      }

      items.forEach(item => {
        const row = document.createElement('tr');
        const isSelected = selectedPaths.has(item.path);
        if (isSelected) row.classList.add('selected');

        const isImage = !item.isDirectory && getFileType(item.name) === 'image';
        const rawUrl = `/api/raw?path=${encodeURIComponent(item.path)}&token=${encodeURIComponent(token)}`;
        const iconHtml = isImage
          ? `<div class="table-thumbnail"><img src="${rawUrl}" loading="lazy" alt="${escapeHtml(item.name)}" onerror="this.onerror=null; this.parentElement.innerHTML=SVG_ICONS.image(18);"></div>`
          : `<div class="file-icon">${getFileSvg(item.name, item.isDirectory, 20)}</div>`;
        const sizeStr = item.isDirectory ? '-' : formatBytes(item.size);
        const dateStr = new Date(item.modified).toLocaleDateString() + ' ' + new Date(item.modified).toLocaleTimeString([], {hour: '2-digit', minute:'2-digit'});

        row.innerHTML = `
          <td style="text-align:center;">
            <input type="checkbox" class="item-checkbox" ${isSelected ? 'checked' : ''} onchange="handleItemSelect('${escapeQuotes(item.path)}', this.checked)">
          </td>
          <td>
            <div class="file-name" title="${escapeHtml(item.name)}" onclick="${item.isDirectory ? `loadFiles('${escapeQuotes(item.path)}')` : `openPreview('${escapeQuotes(item.path)}', '${escapeQuotes(item.name)}', ${item.size}, '${item.modified}')`}">
              ${iconHtml}
              <span class="file-name-text">${escapeHtml(item.name)}</span>
            </div>
          </td>
          <td style="color:var(--text-muted); font-size:0.85rem;">${sizeStr}</td>
          <td style="color:var(--text-muted); font-size:0.85rem;">${dateStr}</td>
          <td>
            <div class="item-actions">
              ${!item.isDirectory ? `
                <button class="btn-action-preview" title="Preview File" onclick="openPreview('${escapeQuotes(item.path)}', '${escapeQuotes(item.name)}', ${item.size}, '${item.modified}')">
                  ${SVG_ICONS.eye(14)} Preview
                </button>
                <button class="btn-action-icon" title="Download File" onclick="downloadFile('${escapeQuotes(item.path)}')">
                  ${SVG_ICONS.download(14)}
                </button>
              ` : ''}
              <button class="btn-action-icon" title="Rename" onclick="openRenameModal('${escapeQuotes(item.path)}', '${escapeQuotes(item.name)}')">
                ${SVG_ICONS.edit(14)}
              </button>
              <button class="btn-action-danger" title="Delete" onclick="deleteItem('${escapeQuotes(item.path)}')">
                ${SVG_ICONS.trash(14)}
              </button>
            </div>
          </td>
        `;
        tbody.appendChild(row);
      });
    }

    function renderGridView(items) {
      const container = document.getElementById('file-grid-container');
      container.innerHTML = '';

      if (items.length === 0) {
        container.innerHTML = '<div class="empty-state" style="grid-column: 1 / -1;">No files or folders matching current view</div>';
        return;
      }

      items.forEach(item => {
        const card = document.createElement('div');
        const isSelected = selectedPaths.has(item.path);
        card.className = `grid-card${isSelected ? ' selected' : ''}`;

        const isImage = !item.isDirectory && getFileType(item.name) === 'image';
        const rawUrl = `/api/raw?path=${encodeURIComponent(item.path)}&token=${encodeURIComponent(token)}`;
        const previewBoxHtml = isImage
          ? `<div class="grid-preview-box" onclick="${item.isDirectory ? `loadFiles('${escapeQuotes(item.path)}')` : `openPreview('${escapeQuotes(item.path)}', '${escapeQuotes(item.name)}', ${item.size}, '${item.modified}')`}"><img src="${rawUrl}" class="grid-thumbnail-img" loading="lazy" alt="${escapeHtml(item.name)}" onerror="this.onerror=null; this.parentElement.innerHTML=SVG_ICONS.image(44);"></div>`
          : `<div class="grid-preview-box" onclick="${item.isDirectory ? `loadFiles('${escapeQuotes(item.path)}')` : `openPreview('${escapeQuotes(item.path)}', '${escapeQuotes(item.name)}', ${item.size}, '${item.modified}')`}">${getFileSvg(item.name, item.isDirectory, 44)}</div>`;
        const sizeStr = item.isDirectory ? 'Folder' : formatBytes(item.size);

        card.innerHTML = `
          <div class="grid-checkbox-wrapper" onclick="event.stopPropagation()">
            <input type="checkbox" class="grid-checkbox" ${isSelected ? 'checked' : ''} onchange="handleItemSelect('${escapeQuotes(item.path)}', this.checked)">
          </div>
          ${previewBoxHtml}
          <div class="grid-title" title="${escapeHtml(item.name)}" onclick="${item.isDirectory ? `loadFiles('${escapeQuotes(item.path)}')` : `openPreview('${escapeQuotes(item.path)}', '${escapeQuotes(item.name)}', ${item.size}, '${item.modified}')`}">
            ${escapeHtml(item.name)}
          </div>
          <div class="grid-meta">${sizeStr}</div>
          <div class="grid-actions">
            ${!item.isDirectory ? `
              <button class="btn-action-preview" title="Preview" onclick="openPreview('${escapeQuotes(item.path)}', '${escapeQuotes(item.name)}', ${item.size}, '${item.modified}')">${SVG_ICONS.eye(14)}</button>
              <button class="btn-action-icon" title="Download" onclick="downloadFile('${escapeQuotes(item.path)}')">${SVG_ICONS.download(14)}</button>
            ` : ''}
            <button class="btn-action-icon" title="Rename" onclick="openRenameModal('${escapeQuotes(item.path)}', '${escapeQuotes(item.name)}')">${SVG_ICONS.edit(14)}</button>
            <button class="btn-action-danger" title="Delete" onclick="deleteItem('${escapeQuotes(item.path)}')">${SVG_ICONS.trash(14)}</button>
          </div>
        `;
        container.appendChild(card);
      });
    }

    // --- Multi-Select Handlers ---

    function handleItemSelect(path, isChecked) {
      if (isChecked) {
        selectedPaths.add(path);
      } else {
        selectedPaths.delete(path);
      }
      updateSelectionUI();
    }

    function toggleSelectAll(isChecked) {
      if (isChecked) {
        currentFilteredItems.forEach(i => selectedPaths.add(i.path));
      } else {
        currentFilteredItems.forEach(i => selectedPaths.delete(i.path));
      }
      updateSelectionUI();
      document.querySelectorAll('.item-checkbox').forEach(cb => {
        if (cb.id !== 'select-all-cb') cb.checked = isChecked;
      });
      document.querySelectorAll('.grid-checkbox').forEach(cb => cb.checked = isChecked);
      document.querySelectorAll('tbody tr').forEach(tr => {
        if (isChecked) tr.classList.add('selected');
        else tr.classList.remove('selected');
      });
      document.querySelectorAll('.grid-card').forEach(c => {
        if (isChecked) c.classList.add('selected');
        else c.classList.remove('selected');
      });
    }

    function clearSelection() {
      selectedPaths.clear();
      updateSelectionUI();
      document.querySelectorAll('.item-checkbox').forEach(cb => cb.checked = false);
      document.querySelectorAll('.grid-checkbox').forEach(cb => cb.checked = false);
      document.querySelectorAll('tbody tr.selected').forEach(tr => tr.classList.remove('selected'));
      document.querySelectorAll('.grid-card.selected').forEach(c => c.classList.remove('selected'));
    }

    function updateSelectionUI() {
      const bar = document.getElementById('selection-bar');
      const countEl = document.getElementById('selection-count');
      const allCb = document.getElementById('select-all-cb');

      if (selectedPaths.size > 0) {
        bar.classList.add('active');
        countEl.innerText = `${selectedPaths.size} ${selectedPaths.size === 1 ? 'item' : 'items'} selected`;
      } else {
        bar.classList.remove('active');
      }

      if (allCb && currentFilteredItems.length > 0) {
        const visibleSelectedCount = currentFilteredItems.filter(i => selectedPaths.has(i.path)).length;
        if (visibleSelectedCount === currentFilteredItems.length) {
          allCb.checked = true;
          allCb.indeterminate = false;
        } else if (visibleSelectedCount > 0) {
          allCb.checked = false;
          allCb.indeterminate = true;
        } else {
          allCb.checked = false;
          allCb.indeterminate = false;
        }
      }
    }

    async function deleteSelectedFiles() {
      if (selectedPaths.size === 0) return;
      if (!confirm(`Are you sure you want to delete ${selectedPaths.size} selected item(s)?`)) return;

      try {
        const res = await fetch('/api/delete', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${token}` },
          body: JSON.stringify({ paths: Array.from(selectedPaths) })
        });
        const data = await res.json();
        if (data.success) {
          showToast(`Deleted ${data.count || selectedPaths.size} item(s)`, 'success');
          selectedPaths.clear();
          loadFiles(currentPath);
        } else {
          showToast(data.error || 'Failed to delete items', 'error');
        }
      } catch (err) {
        showToast('Error deleting selected items', 'error');
      }
    }

    function downloadSelectedFiles() {
      if (selectedPaths.size === 0) return;
      const filePaths = Array.from(selectedPaths).filter(p => {
        const item = allItems.find(i => i.path === p);
        return item && !item.isDirectory;
      });

      if (filePaths.length === 0) {
        showToast('No downloadable files selected', 'info');
        return;
      }

      showToast(`Starting download for ${filePaths.length} file(s)...`, 'info');
      filePaths.forEach((path, idx) => {
        setTimeout(() => {
          const iframe = document.createElement('iframe');
          iframe.style.display = 'none';
          iframe.src = `/api/download?path=${encodeURIComponent(path)}&token=${encodeURIComponent(token)}`;
          document.body.appendChild(iframe);
          setTimeout(() => document.body.removeChild(iframe), 6000);
        }, idx * 400);
      });
    }

    // --- File Preview Engine ---

    function getFileType(filename) {
      const ext = filename.split('.').pop().toLowerCase();
      if (['jpg','jpeg','png','gif','webp','svg','bmp','ico'].includes(ext)) return 'image';
      if (['mp4','webm','ogg','ogv','mov','mkv','avi'].includes(ext)) return 'video';
      if (['mp3','wav','ogg','oga','opus','m4a','aac','flac'].includes(ext)) return 'audio';
      if (ext === 'pdf') return 'pdf';
      if (['txt','log','md','json','js','mjs','ts','css','html','htm','xml','dart','py','java','c','cpp','h','sh','bat','yaml','yml','csv','sql','env'].includes(ext)) return 'text';
      return 'other';
    }

    async function openPreview(path, name, size, modified) {
      currentPreviewFile = { path, name, size, modified };
      currentPreviewText = '';
      isEditingText = false;

      const modal = document.getElementById('preview-modal');
      const iconEl = document.getElementById('preview-icon');
      const titleEl = document.getElementById('preview-title');
      const metaEl = document.getElementById('preview-meta');
      const bodyEl = document.getElementById('preview-body');
      const copyBtn = document.getElementById('preview-copy-btn');
      const editBtn = document.getElementById('preview-edit-btn');
      const saveBtn = document.getElementById('preview-save-btn');

      iconEl.innerHTML = getFileSvg(name, false, 28);
      titleEl.innerText = name;
      titleEl.title = name;
      const dateStr = new Date(modified).toLocaleString();
      metaEl.innerText = `${formatBytes(size)} • Modified ${dateStr}`;
      copyBtn.style.display = 'none';
      editBtn.style.display = 'none';
      saveBtn.style.display = 'none';

      updatePreviewNavigation();

      const rawUrl = `/api/raw?path=${encodeURIComponent(path)}&token=${encodeURIComponent(token)}`;
      const fileType = getFileType(name);

      bodyEl.innerHTML = '';
      modal.style.display = 'flex';

      if (fileType === 'image') {
        bodyEl.innerHTML = `<img src="${rawUrl}" class="preview-img" alt="${escapeHtml(name)}">`;
      } else if (fileType === 'video') {
        bodyEl.innerHTML = `
          <video controls autoplay playsinline class="preview-video">
            <source src="${rawUrl}">
            Your browser does not support the video tag.
          </video>
        `;
      } else if (fileType === 'audio') {
        bodyEl.innerHTML = `
          <div class="preview-audio-card">
            <div class="preview-audio-disc">
              ${SVG_ICONS.audio(42)}
            </div>
            <div class="preview-audio-title">${escapeHtml(name)}</div>
            <div class="preview-audio-size">${formatBytes(size)}</div>
            <audio controls autoplay style="width: 100%; margin-top: 0.5rem;">
              <source src="${rawUrl}">
              Your browser does not support audio playback.
            </audio>
          </div>
        `;
      } else if (fileType === 'pdf') {
        bodyEl.innerHTML = `
          <iframe src="${rawUrl}" class="preview-iframe" title="${escapeHtml(name)}"></iframe>
        `;
      } else if (fileType === 'text') {
        copyBtn.style.display = 'inline-flex';
        editBtn.style.display = 'inline-flex';
        bodyEl.innerHTML = '<div style="color:var(--text-muted); font-size:0.95rem;">Loading text content...</div>';
        try {
          const res = await fetch(rawUrl);
          if (!res.ok) throw new Error('Status ' + res.status);
          const text = await res.text();
          currentPreviewText = text;
          bodyEl.innerHTML = `<pre class="preview-code-box"><code>${escapeHtml(text)}</code></pre>`;
        } catch (err) {
          bodyEl.innerHTML = `<div style="color:var(--danger); padding:2rem;">Failed to load text preview: ${err.message}</div>`;
        }
      } else {
        bodyEl.innerHTML = `
          <div class="preview-unsupported">
            <div style="width:64px; height:64px; color:#94A3B8; margin-bottom:0.5rem;">${SVG_ICONS.archive(64)}</div>
            <div style="font-size:1.15rem; font-weight:700; color:#F8FAFC;">${escapeHtml(name)}</div>
            <p style="color:#94A3B8; margin-top:0.25rem;">In-browser preview is not available for this file type.</p>
            <button class="btn-primary" onclick="downloadCurrentPreview()" style="margin-top:1.25rem; padding:0.75rem 1.5rem; font-size:0.95rem;">
              ${SVG_ICONS.download(16)} Download File (${formatBytes(size)})
            </button>
          </div>
        `;
      }
    }

    function updatePreviewNavigation() {
      const prevBtn = document.getElementById('preview-prev-btn');
      const nextBtn = document.getElementById('preview-next-btn');
      if (!prevBtn || !nextBtn || !currentPreviewFile) return;

      const previewable = currentFilteredItems.filter(i => !i.isDirectory);
      if (previewable.length <= 1) {
        prevBtn.style.display = 'none';
        nextBtn.style.display = 'none';
        return;
      }

      prevBtn.style.display = 'flex';
      nextBtn.style.display = 'flex';
      const idx = previewable.findIndex(i => i.path === currentPreviewFile.path);
      prevBtn.disabled = (idx <= 0);
      nextBtn.disabled = (idx >= previewable.length - 1);
    }

    function navigatePreview(direction) {
      if (!currentPreviewFile) return;
      const previewable = currentFilteredItems.filter(i => !i.isDirectory);
      const idx = previewable.findIndex(i => i.path === currentPreviewFile.path);
      const newIdx = idx + direction;
      if (newIdx >= 0 && newIdx < previewable.length) {
        const nextItem = previewable[newIdx];
        openPreview(nextItem.path, nextItem.name, nextItem.size, nextItem.modified);
      }
    }

    function toggleEditMode() {
      const bodyEl = document.getElementById('preview-body');
      const editBtn = document.getElementById('preview-edit-btn');
      const saveBtn = document.getElementById('preview-save-btn');
      isEditingText = !isEditingText;

      if (isEditingText) {
        bodyEl.innerHTML = `<textarea id="preview-editor-textarea" class="preview-editor-textarea" spellcheck="false">${escapeHtml(currentPreviewText)}</textarea>`;
        editBtn.style.display = 'none';
        saveBtn.style.display = 'inline-flex';
        const ta = document.getElementById('preview-editor-textarea');
        if (ta) ta.focus();
      } else {
        bodyEl.innerHTML = `<pre class="preview-code-box"><code>${escapeHtml(currentPreviewText)}</code></pre>`;
        editBtn.style.display = 'inline-flex';
        saveBtn.style.display = 'none';
      }
    }

    async function saveEditedText() {
      const ta = document.getElementById('preview-editor-textarea');
      if (!ta || !currentPreviewFile) return;

      const saveBtn = document.getElementById('preview-save-btn');
      const origText = saveBtn.innerHTML;
      saveBtn.disabled = true;
      saveBtn.innerText = 'Saving...';

      try {
        const res = await fetch('/api/save', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${token}` },
          body: JSON.stringify({ path: currentPreviewFile.path, content: ta.value })
        });
        const data = await res.json();
        if (data.success) {
          currentPreviewText = ta.value;
          showToast('File saved successfully!', 'success');
          toggleEditMode();
          loadFiles(currentPath);
        } else {
          showToast(data.error || 'Failed to save file', 'error');
        }
      } catch (err) {
        showToast('Error saving file: ' + err.message, 'error');
      } finally {
        saveBtn.disabled = false;
        saveBtn.innerHTML = origText;
      }
    }

    function closePreviewModal() {
      const modal = document.getElementById('preview-modal');
      modal.style.display = 'none';
      const bodyEl = document.getElementById('preview-body');
      const media = bodyEl.querySelectorAll('video, audio');
      media.forEach(m => {
        m.pause();
        m.src = '';
      });
      bodyEl.innerHTML = '';
      currentPreviewFile = null;
      currentPreviewText = '';
      isEditingText = false;
      document.getElementById('preview-copy-btn').style.display = 'none';
      document.getElementById('preview-edit-btn').style.display = 'none';
      document.getElementById('preview-save-btn').style.display = 'none';
    }

    function downloadCurrentPreview() {
      if (!currentPreviewFile) return;
      downloadFile(currentPreviewFile.path);
    }

    function openPreviewInTab() {
      if (!currentPreviewFile) return;
      const rawUrl = `/api/raw?path=${encodeURIComponent(currentPreviewFile.path)}&token=${encodeURIComponent(token)}`;
      window.open(rawUrl, '_blank');
    }

    async function copyPreviewText() {
      if (!currentPreviewText) return;
      try {
        await navigator.clipboard.writeText(currentPreviewText);
        showToast('Text copied to clipboard!', 'success');
      } catch (err) {
        const ta = document.createElement('textarea');
        ta.value = currentPreviewText;
        document.body.appendChild(ta);
        ta.select();
        document.execCommand('copy');
        document.body.removeChild(ta);
        showToast('Text copied to clipboard!', 'success');
      }
    }

    function downloadFile(path) {
      window.location.href = `/api/download?path=${encodeURIComponent(path)}&token=${encodeURIComponent(token)}`;
    }

    // --- Drag and Drop File Upload ---

    function setupDragAndDrop() {
      const overlay = document.getElementById('drop-overlay');
      let dragCounter = 0;

      window.addEventListener('dragenter', (e) => {
        e.preventDefault();
        dragCounter++;
        if (currentUser) overlay.style.display = 'flex';
      });

      window.addEventListener('dragleave', (e) => {
        e.preventDefault();
        dragCounter--;
        if (dragCounter <= 0) {
          overlay.style.display = 'none';
          dragCounter = 0;
        }
      });

      window.addEventListener('dragover', (e) => {
        e.preventDefault();
      });

      window.addEventListener('drop', async (e) => {
        e.preventDefault();
        dragCounter = 0;
        overlay.style.display = 'none';
        if (!currentUser) return;

        const files = e.dataTransfer.files;
        if (files && files.length > 0) {
          await uploadMultipleFiles(Array.from(files));
        }
      });
    }

    async function uploadSelectedFiles(e) {
      const files = Array.from(e.target.files);
      if (files.length === 0) return;
      await uploadMultipleFiles(files);
      e.target.value = '';
    }

    function uploadSingleFileWithProgress(file, index, total) {
      return new Promise((resolve, reject) => {
        const xhr = new XMLHttpRequest();
        const card = document.getElementById('upload-progress-card');
        const titleEl = document.getElementById('upload-card-title');
        const filenameEl = document.getElementById('upload-card-filename');
        const pctEl = document.getElementById('upload-card-pct');
        const barFill = document.getElementById('upload-bar-fill');
        const bytesEl = document.getElementById('upload-bytes');
        const queueEl = document.getElementById('upload-queue-count');

        card.classList.add('active');
        titleEl.innerText = `Uploading (${index + 1}/${total})...`;
        filenameEl.innerText = file.name;
        filenameEl.title = file.name;
        queueEl.innerText = `${index + 1} of ${total}`;
        pctEl.innerText = '0%';
        barFill.style.width = '0%';
        bytesEl.innerText = `0 / ${formatBytes(file.size)}`;

        xhr.upload.onprogress = (e) => {
          if (e.lengthComputable) {
            const pct = Math.round((e.loaded / e.total) * 100);
            pctEl.innerText = `${pct}%`;
            barFill.style.width = `${pct}%`;
            bytesEl.innerText = `${formatBytes(e.loaded)} / ${formatBytes(e.total)}`;
          }
        };

        xhr.onload = () => {
          if (xhr.status >= 200 && xhr.status < 300) {
            try {
              const res = JSON.parse(xhr.responseText);
              if (res.success) {
                resolve(res);
              } else {
                reject(new Error(res.error || 'Upload error'));
              }
            } catch (_) {
              resolve();
            }
          } else {
            reject(new Error(`HTTP ${xhr.status}`));
          }
        };

        xhr.onerror = () => reject(new Error('Network connection error'));

        xhr.open('POST', `/api/upload?path=${encodeURIComponent(currentPath)}&filename=${encodeURIComponent(file.name)}`);
        xhr.setRequestHeader('Authorization', `Bearer ${token}`);
        xhr.send(file);
      });
    }

    async function uploadMultipleFiles(files) {
      if (!files || files.length === 0) return;
      const card = document.getElementById('upload-progress-card');
      const titleEl = document.getElementById('upload-card-title');
      const barFill = document.getElementById('upload-bar-fill');
      const pctEl = document.getElementById('upload-card-pct');

      let failed = 0;
      for (let i = 0; i < files.length; i++) {
        try {
          await uploadSingleFileWithProgress(files[i], i, files.length);
        } catch (err) {
          failed++;
          showToast(`Upload error for ${files[i].name}: ${err.message}`, 'error');
        }
      }

      titleEl.innerText = failed > 0 ? `Finished with ${failed} error(s)` : 'Upload Complete!';
      pctEl.innerText = '100%';
      barFill.style.width = '100%';
      setTimeout(() => {
        card.classList.remove('active');
      }, 2500);

      showToast(failed > 0 ? `Upload finished with ${failed} error(s)` : 'All files uploaded successfully!', failed > 0 ? 'error' : 'success');
      loadFiles(currentPath);
    }

    function openMkdirModal() {
      openModal('Create New Folder', '', async (val) => {
        if (!val.trim()) return;
        const res = await fetch('/api/mkdir', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${token}` },
          body: JSON.stringify({ parentPath: currentPath, name: val.trim() })
        });
        const data = await res.json();
        if (data.success) {
          showToast('Folder created', 'success');
          loadFiles(currentPath);
        } else {
          showToast(data.error || 'Failed to create folder', 'error');
        }
      });
    }

    function openRenameModal(path, currentName) {
      openModal(`Rename "${currentName}"`, currentName, async (val) => {
        if (!val.trim() || val.trim() === currentName) return;
        const res = await fetch('/api/rename', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${token}` },
          body: JSON.stringify({ oldPath: path, newName: val.trim() })
        });
        const data = await res.json();
        if (data.success) {
          showToast('Renamed successfully', 'success');
          loadFiles(currentPath);
        } else {
          showToast(data.error || 'Failed to rename', 'error');
        }
      });
    }

    async function deleteItem(path) {
      if (!confirm(`Are you sure you want to delete this item?`)) return;
      try {
        const res = await fetch('/api/delete', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${token}` },
          body: JSON.stringify({ path })
        });
        const data = await res.json();
        if (data.success) {
          showToast('Deleted successfully', 'success');
          loadFiles(currentPath);
        } else {
          showToast(data.error || 'Failed to delete', 'error');
        }
      } catch (e) {
        showToast('Error deleting item', 'error');
      }
    }

    // Modal helpers
    function openModal(title, initialValue, onConfirm) {
      document.getElementById('modal-title').innerText = title;
      const inp = document.getElementById('modal-input');
      inp.value = initialValue;
      document.getElementById('prompt-modal').style.display = 'flex';
      inp.focus();

      const btn = document.getElementById('modal-confirm-btn');
      btn.onclick = () => {
        closeModal();
        onConfirm(inp.value);
      };
    }

    function closeModal() {
      document.getElementById('prompt-modal').style.display = 'none';
    }

    function showToast(msg, type = 'info') {
      const toast = document.getElementById('toast');
      toast.innerText = msg;
      toast.className = `toast ${type}`;
      toast.style.display = 'block';
      setTimeout(() => { toast.style.display = 'none'; }, 3200);
    }

    function formatBytes(bytes) {
      if (!bytes || bytes === 0) return '0 B';
      const k = 1024;
      const sizes = ['B', 'KB', 'MB', 'GB'];
      const i = Math.floor(Math.log(bytes) / Math.log(k));
      return parseFloat((bytes / Math.pow(k, i)).toFixed(1)) + ' ' + sizes[i];
    }

    function escapeHtml(str) {
      if (!str) return '';
      return String(str).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
    }

    function escapeQuotes(str) {
      if (!str) return '';
      return String(str).replace(/\\/g, '\\\\').replace(/'/g, "\\'");
    }
  </script>
</body>
</html>
''';
}
