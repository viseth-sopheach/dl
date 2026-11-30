import 'dart:io';

abstract interface class StorageService {
  Future<Directory> downloadsDirectory();
  Future<Directory> tempDirectory();

  /// Deterministic partial-file path for a task's stream part.
  Future<String> tempPartPath(String taskId, int part);

  /// Atomically reserves a unique, sanitized final path.
  Future<String> reserveFinalPath({required String title, required String extension});

  /// 0 when the file does not exist.
  Future<int> fileLength(String path);
  Future<bool> exists(String path);
  Future<void> deleteFileIfExists(String path);
  Future<void> deleteTempFiles(String taskId);

  /// Returns bytes freed.
  Future<int> clearTemp({Set<String> keepTaskIds = const {}});

  /// Absolute path or null to use the default location.
  void setDownloadDirectoryOverride(String? path);
}