import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/errors/failure.dart';

/// SQLite holds metadata and settings only. Media files live on the filesystem.
final class AppDatabase {
  AppDatabase._(this._db);

  final Database _db;

  static const _version = 1;

  static Future<AppDatabase> open({String? path, DatabaseFactory? factory}) async {
    final f = factory ?? databaseFactory;
    final resolved = path ?? p.join(await f.getDatabasesPath(), 'vidglass.db');
    final db = await f.openDatabase(
      resolved,
      options: OpenDatabaseOptions(version: _version, onCreate: _onCreate),
    );
    return AppDatabase._(db);
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE downloads (
        id TEXT PRIMARY KEY,
        url TEXT NOT NULL,
        platform TEXT NOT NULL,
        title TEXT NOT NULL,
        thumbnail_url TEXT,
        author TEXT,
        quality TEXT NOT NULL,
        format TEXT NOT NULL,
        video_stream_url TEXT NOT NULL,
        audio_stream_url TEXT,
        file_path TEXT,
        file_size INTEGER,
        downloaded_bytes INTEGER NOT NULL DEFAULT 0,
        completed_parts INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL,
        error_message TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )''');
    await db.execute('CREATE INDEX idx_downloads_status ON downloads(status)');
    await db.execute('CREATE INDEX idx_downloads_created ON downloads(created_at)');
    await db.execute('CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
  }

  /// Runs [body], converting database errors into [StorageFailure].
  Future<T> run<T>(Future<T> Function(Database db) body) async {
    try {
      return await body(_db);
    } on DatabaseException catch (e) {
      throw StorageFailure(cause: e);
    }
  }

  Future<void> close() => _db.close();
}