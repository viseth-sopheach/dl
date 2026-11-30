import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/errors/failure.dart';
import '../../core/utils/file_name.dart';
import 'storage_service.dart';

typedef DirectoryProvider = Future<Directory> Function();

/// Android: app-specific external storage (no storage permission needed).
/// iOS: app Documents (shareable through Files when enabled in Info.plist).
final class LocalStorageService implements StorageService {
  LocalStorageService({DirectoryProvider? documents, DirectoryProvider? temporary})
      : _documents = documents ?? getApplicationDocumentsDirectory,
        _temporary = temporary ?? getTemporaryDirectory;

  final DirectoryProvider _documents;
  final DirectoryProvider _temporary;
  String? _overridePath;

  static final _safeId = RegExp(r'^[A-Za-z0-9_-]+$');

  @override
  void setDownloadDirectoryOverride(String? path) {
    _overridePath = (path != null && p.isAbsolute(path)) ? path : null;
  }

  @override
  Future<Directory> downloadsDirectory() async {
    final custom = _overridePath;
    if (custom != null) return _ensure(Directory(custom));
    final base = (Platform.isAndroid ? await getExternalStorageDirectory() : null) ?? await _documents();
    return _ensure(Directory(p.join(base.path, 'VidGlass')));
  }

  @override
  Future<Directory> tempDirectory() async =>
      _ensure(Directory(p.join((await _temporary()).path, 'vidglass')));

  @override
  Future<String> tempPartPath(String taskId, int part) async {
    if (!_safeId.hasMatch(taskId)) throw const StorageFailure(cause: 'invalid task id');
    return p.join((await tempDirectory()).path, '$taskId.part$part');
  }

  @override
  Future<String> reserveFinalPath({required String title, required String extension}) async {
    final dir = await downloadsDirectory();
    final name = sanitizeFileName(title);
    final ext = extension.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final suffix = ext.isEmpty ? '' : '.$ext';
    for (var n = 0; n < 1000; n++) {
      final candidate = p.join(dir.path, n == 0 ? '$name$suffix' : '$name ($n)$suffix');
      try {
        await File(candidate).create(exclusive: true);
        return candidate;
      } on FileSystemException {
        continue; // exists, or lost a race: try next name
      }
    }
    throw const StorageFailure(cause: 'no free file name');
  }

  @override
  Future<int> fileLength(String path) async {
    final file = File(path);
    return await file.exists() ? file.length() : 0;
  }

  @override
  Future<bool> exists(String path) => File(path).exists();

  @override
  Future<void> deleteFileIfExists(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } on FileSystemException catch (e) {
      throw StorageFailure(cause: e);
    }
  }

  @override
  Future<void> deleteTempFiles(String taskId) async {
    final dir = await tempDirectory();
    await for (final entity in dir.list()) {
      if (entity is File && p.basename(entity.path).startsWith('$taskId.part')) {
        await deleteFileIfExists(entity.path);
      }
    }
  }

  @override
  Future<int> clearTemp({Set<String> keepTaskIds = const {}}) async {
    final dir = await tempDirectory();
    var freed = 0;
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      final owner = p.basename(entity.path).split('.').first;
      if (keepTaskIds.contains(owner)) continue;
      freed += await entity.length();
      await deleteFileIfExists(entity.path);
    }
    return freed;
  }

  Future<Directory> _ensure(Directory dir) async {
    try {
      return await dir.create(recursive: true);
    } on FileSystemException catch (e) {
      throw StorageFailure(cause: e);
    }
  }
}