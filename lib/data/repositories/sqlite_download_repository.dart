import '../database/app_database.dart';
import '../models/download_history.dart';
import '../models/download_status.dart';
import '../models/download_task.dart';
import 'download_repository.dart';

import 'package:sqflite/sqflite.dart';

final class SqliteDownloadRepository implements DownloadRepository {
  SqliteDownloadRepository(this._database);

  final AppDatabase _database;
  static const _table = 'downloads';

  @override
  Future<void> upsert(DownloadTask task) => _database.run(
        (db) => db.insert(_table, task.toMap(), conflictAlgorithm: ConflictAlgorithm.replace),
      );

  @override
  Future<void> updateProgress(DownloadTask task) => _database.run(
        (db) => db.update(
          _table,
          {
            'downloaded_bytes': task.downloadedBytes,
            'file_size': task.fileSize,
            'completed_parts': task.completedParts,
            'updated_at': DateTime.now().millisecondsSinceEpoch,
          },
          where: 'id = ?',
          whereArgs: [task.id],
        ),
      );

  @override
  Future<DownloadTask?> getById(String id) => _database.run((db) async {
        final rows = await db.query(_table, where: 'id = ?', whereArgs: [id], limit: 1);
        return rows.isEmpty ? null : DownloadTask.fromMap(rows.first);
      });

  @override
  Future<List<DownloadTask>> getAll({Set<DownloadStatus>? statuses}) => _database.run((db) async {
        final filter = statuses != null && statuses.isNotEmpty;
        final rows = await db.query(
          _table,
          where: filter ? 'status IN (${List.filled(statuses.length, '?').join(',')})' : null,
          whereArgs: filter ? statuses.map((s) => s.name).toList() : null,
          orderBy: 'created_at DESC',
        );
        return rows.map(DownloadTask.fromMap).toList();
      });

  @override
  Future<void> delete(String id) =>
      _database.run((db) => db.delete(_table, where: 'id = ?', whereArgs: [id]));

  @override
  Future<int> deleteByStatuses(Set<DownloadStatus> statuses) {
    if (statuses.isEmpty) return Future.value(0);
    return _database.run(
      (db) => db.delete(
        _table,
        where: 'status IN (${List.filled(statuses.length, '?').join(',')})',
        whereArgs: statuses.map((s) => s.name).toList(),
      ),
    );
  }

  @override
  Future<List<DownloadHistory>> history() async {
    final completed = await getAll(statuses: {DownloadStatus.completed});
    final items = completed.map((t) => t.toHistory()).whereType<DownloadHistory>().toList()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return items;
  }
}