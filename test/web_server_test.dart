import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:ftp_09_14_20225/core/services/web_server_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WebServerService Tests', () {
    final webServer = WebServerService();

    test('should start and stop web server on local port', () async {
      expect(webServer.isRunning, isFalse);

      final started = await webServer.startServer(port: 8089);
      expect(started, isTrue);
      expect(webServer.isRunning, isTrue);
      expect(webServer.port, equals(8089));

      // Test serving HTML client with responsive layout and preview modal
      HttpOverrides.global = null;
      final client = HttpClient();
      final request = await client.getUrl(Uri.parse('http://127.0.0.1:8089/'));
      final response = await request.close();
      expect(response.statusCode, equals(200));
      expect(response.headers.contentType?.mimeType, equals('text/html'));

      final body = await response.transform(utf8.decoder).join();
      expect(
        body.contains('table-responsive'),
        isTrue,
        reason:
            'Must contain table-responsive container to prevent desktop cutoff',
      );
      expect(
        body.contains('preview-modal'),
        isTrue,
        reason: 'Must contain in-browser file preview modal',
      );
      expect(
        body.contains('col-actions'),
        isTrue,
        reason: 'Must have stable action column to avoid desktop clipping',
      );
      expect(
        body.contains('openPreview'),
        isTrue,
        reason: 'Must have preview launcher function',
      );
      expect(
        body.contains('btn-action-preview'),
        isTrue,
        reason: 'Must have preview action button',
      );
      expect(
        body.contains('sticky-nav-container'),
        isTrue,
        reason: 'Must have sticky control and navigation bar',
      );
      expect(
        body.contains('btn-up'),
        isTrue,
        reason: 'Must have Up navigation button',
      );
      expect(
        body.contains('search-input'),
        isTrue,
        reason: 'Must have instant search input',
      );
      expect(
        body.contains('category-pills'),
        isTrue,
        reason: 'Must have category filter pills',
      );
      expect(
        body.contains('view-switcher'),
        isTrue,
        reason: 'Must have List/Grid view switcher',
      );
      expect(
        body.contains('file-grid-container'),
        isTrue,
        reason: 'Must have Grid/Card view container',
      );
      expect(
        body.contains('drop-overlay'),
        isTrue,
        reason: 'Must have drag and drop upload overlay',
      );
      expect(
        body.contains('btn-logout'),
        isTrue,
        reason: 'Must have prominent exit/logout button',
      );
      expect(
        body.contains('<svg'),
        isTrue,
        reason: 'Must use professional vector SVG icons instead of emojis',
      );
      expect(
        body.contains('table-thumbnail'),
        isTrue,
        reason: 'Must contain table thumbnail image preview container',
      );
      expect(
        body.contains('grid-thumbnail-img'),
        isTrue,
        reason: 'Must contain grid card thumbnail image renderer',
      );
      expect(
        body.contains('selection-bar'),
        isTrue,
        reason: 'Must contain floating selection action bar for bulk actions',
      );
      expect(
        body.contains('upload-progress-card'),
        isTrue,
        reason: 'Must contain real-time upload progress bar and queue',
      );
      expect(
        body.contains('preview-edit-btn'),
        isTrue,
        reason: 'Must contain in-browser text editor toggle button',
      );
      expect(
        body.contains('preview-save-btn'),
        isTrue,
        reason: 'Must contain save changes button for edited text',
      );
      expect(
        body.contains('preview-nav-prev'),
        isTrue,
        reason: 'Must contain previous navigation button for slideshow',
      );
      expect(
        body.contains('preview-nav-next'),
        isTrue,
        reason: 'Must contain next navigation button for slideshow',
      );
      expect(
        body.contains('handleSort'),
        isTrue,
        reason: 'Must contain interactive column sorting function',
      );

      client.close();

      final stopped = await webServer.stopServer();
      expect(stopped, isTrue);
      expect(webServer.isRunning, isFalse);
    });
  });
}
