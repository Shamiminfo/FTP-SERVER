import 'dart:io';
import 'package:path_provider/path_provider.dart';

class FolderScannerService {
  static final FolderScannerService _instance =
      FolderScannerService._internal();
  factory FolderScannerService() => _instance;
  FolderScannerService._internal();

  /// Scan device folders dynamically and return only existing folders
  Future<List<DeviceFolder>> scanDeviceFolders() async {
    List<DeviceFolder> folders = [];

    try {
      // Get main storage directory
      final externalStorageDir = await getExternalStorageDirectory();
      if (externalStorageDir != null) {
        // Get the main storage path (like /storage/emulated/0)
        final mainStoragePath = externalStorageDir.path.split(
          '/Android/data',
        )[0];

        // Add main storage
        folders.add(
          DeviceFolder(
            path: mainStoragePath,
            name: 'Internal Storage',
            description: 'Internal device storage',
            icon: 'storage',
            isMainStorage: true,
          ),
        );

        // Scan for actual existing folders in main storage
        final mainStorageDir = Directory(mainStoragePath);
        if (await mainStorageDir.exists()) {
          final subFolders = await _scanDirectory(
            mainStorageDir,
            mainStoragePath,
          );
          folders.addAll(subFolders);
        }
      } else {
        // Fallback to standard Android storage
        const mainStoragePath = '/storage/emulated/0';
        folders.add(
          DeviceFolder(
            path: mainStoragePath,
            name: 'Internal Storage',
            description: 'Internal device storage',
            icon: 'storage',
            isMainStorage: true,
          ),
        );

        // Scan for actual existing folders
        final mainStorageDir = Directory(mainStoragePath);
        if (await mainStorageDir.exists()) {
          final subFolders = await _scanDirectory(
            mainStorageDir,
            mainStoragePath,
          );
          folders.addAll(subFolders);
        }
      }

      // Get external storage directories (SD Card, USB, etc.)
      final externalDirs = await getExternalStorageDirectories();
      if (externalDirs != null) {
        for (final dir in externalDirs) {
          final path = dir.path;
          if (path.contains('/storage/') && !path.contains('/Android/data')) {
            // Extract storage root (like /storage/1234-5678)
            final parts = path.split('/');
            if (parts.length >= 3) {
              final storageRoot = '/${parts[1]}/${parts[2]}';
              final storageDir = Directory(storageRoot);

              if (await storageDir.exists()) {
                folders.add(
                  DeviceFolder(
                    path: storageRoot,
                    name: 'SD Card',
                    description: 'External storage device',
                    icon: 'sd_card',
                    isMainStorage: false,
                  ),
                );

                // Scan subfolders in external storage
                final subFolders = await _scanDirectory(
                  storageDir,
                  storageRoot,
                );
                folders.addAll(subFolders);
              }
            }
          }
        }
      }

      // Remove duplicates and sort
      folders = _removeDuplicates(folders);
      folders = _sortFolders(folders);
    } catch (e) {
      print('Error scanning device folders: $e');
      // Return at least the main storage if scanning fails
      if (folders.isEmpty) {
        folders.add(
          DeviceFolder(
            path: '/storage/emulated/0',
            name: 'Internal Storage',
            description: 'Internal device storage',
            icon: 'storage',
            isMainStorage: true,
          ),
        );
      }
    }

    return folders;
  }

  /// Scan a directory and return existing subfolders
  Future<List<DeviceFolder>> _scanDirectory(
    Directory dir,
    String basePath,
  ) async {
    List<DeviceFolder> folders = [];

    try {
      final entities = await dir.list().toList();

      for (final entity in entities) {
        if (entity is Directory) {
          final folderName = entity.path.split('/').last;

          // Skip hidden folders and system folders
          if (folderName.startsWith('.') ||
              folderName == 'Android' ||
              folderName == 'lost+found') {
            continue;
          }

          // Get folder info
          final relativePath = entity.path.replaceFirst('$basePath/', '');
          final folderInfo = _getFolderInfo(folderName, relativePath);

          folders.add(
            DeviceFolder(
              path: entity.path,
              name: folderInfo.name,
              description: folderInfo.description,
              icon: folderInfo.icon,
              isMainStorage: false,
            ),
          );
        }
      }
    } catch (e) {
      print('Error scanning directory ${dir.path}: $e');
    }

    return folders;
  }

  /// Get folder information based on folder name
  _FolderInfo _getFolderInfo(String folderName, String relativePath) {
    // Use the same file manager icon for all folders
    switch (folderName.toLowerCase()) {
      case 'download':
      case 'downloads':
        return _FolderInfo('Download', 'Downloaded files', 'file_manager');
      case 'documents':
        return _FolderInfo('Documents', 'Documents and files', 'file_manager');
      case 'pictures':
      case 'dcim':
        return _FolderInfo('Pictures', 'Photos and images', 'file_manager');
      case 'music':
        return _FolderInfo('Music', 'Music and audio files', 'file_manager');
      case 'movies':
      case 'videos':
        return _FolderInfo('Movies', 'Videos and movies', 'file_manager');
      case 'alarms':
        return _FolderInfo('Alarms', 'Alarm sounds', 'file_manager');
      case 'notifications':
        return _FolderInfo(
          'Notifications',
          'Notification sounds',
          'file_manager',
        );
      case 'podcasts':
        return _FolderInfo('Podcasts', 'Podcast files', 'file_manager');
      case 'ringtones':
        return _FolderInfo('Ringtones', 'Ringtone files', 'file_manager');
      case 'audiobooks':
        return _FolderInfo('Audiobooks', 'Audiobook files', 'file_manager');
      case 'bluetooth':
        return _FolderInfo('Bluetooth', 'Bluetooth files', 'file_manager');
      default:
        // For unknown folders, use the actual folder name
        return _FolderInfo(folderName, 'Folder', 'file_manager');
    }
  }

  /// Remove duplicate folders
  List<DeviceFolder> _removeDuplicates(List<DeviceFolder> folders) {
    final seen = <String>{};
    return folders.where((folder) => seen.add(folder.path)).toList();
  }

  /// Sort folders in a user-friendly order
  List<DeviceFolder> _sortFolders(List<DeviceFolder> folders) {
    folders.sort((a, b) {
      // Main storage first
      if (a.isMainStorage && !b.isMainStorage) return -1;
      if (!a.isMainStorage && b.isMainStorage) return 1;

      // Then by name alphabetically
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    return folders;
  }
}

class DeviceFolder {
  final String path;
  final String name;
  final String description;
  final String icon;
  final bool isMainStorage;

  DeviceFolder({
    required this.path,
    required this.name,
    required this.description,
    required this.icon,
    required this.isMainStorage,
  });

  @override
  String toString() {
    return 'DeviceFolder(path: $path, name: $name, description: $description)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DeviceFolder && other.path == path;
  }

  @override
  int get hashCode => path.hashCode;
}

class _FolderInfo {
  final String name;
  final String description;
  final String icon;

  _FolderInfo(this.name, this.description, this.icon);
}
