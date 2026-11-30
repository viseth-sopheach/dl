import 'dart:async';

import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/app_settings.dart';
import 'settings_repository.dart';

final class SqliteSettingsRepository implements SettingsRepository {
  SqliteSettingsRepository(this._database);

  final AppDatabase _database;
  final _changes = StreamController<AppSettings>.broadcast();

  @override
  Future<AppSettings> load() => _database.run((db) async {
        final rows = await db.query('settings');
        return AppSettings.fromStorage({
          for (final r in rows) r['key']! as String: r['value']! as String,
        });
      });

  @override
  Future<void> save(AppSettings settings) async {
    await _database.run((db) async {
      final batch = db.batch();
      settings.toStorage().forEach((key, value) {
        batch.insert('settings', {'key': key, 'value': value},
            conflictAlgorithm: ConflictAlgorithm.replace);
      });
      await batch.commit(noResult: true);
    });
    if (!_changes.isClosed) _changes.add(settings);
  }

  @override
  Stream<AppSettings> watch() => _changes.stream;
}