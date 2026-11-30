import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:vidglass/data/database/app_database.dart';
import 'package:vidglass/data/models/app_settings.dart';
import 'package:vidglass/data/models/download_status.dart';
import 'package:vidglass/data/repositories/sqlite_download_repository.dart';
import 'package:vidglass/data/repositories/sqlite_settings_repository.dart';

import '../test_helpers.dart';

void main() {
  late AppDatabase db;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    db = await AppDatabase.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
  });

  tearDown(() => db.close());

  group('SqliteDownloadRepository', () {
    test('save, retrieve, update, delete', () async {
      final repo = SqliteDownloadRepository(db);
      final task = fakeTask(id: 't1');

      await repo.upsert(task);
      expect((await repo.getById('t1'))!.title, 'Sample');

      await repo.updateProgress(task.copyWith(downloadedBytes: 400, completedParts: 1));
      final updated = (await repo.getById('t1'))!;
      expect(updated.downloadedBytes, 400);
      expect(updated.completedParts, 1);

      await repo.delete('t1');
      expect(await repo.getById('t1'), isNull);
    });

    test('filters by status, orders newest first, builds history', () async {
      final repo = SqliteDownloadRepository(db);
      final t0 = DateTime(2026, 1, 1);
      await repo.upsert(fakeTask(id: 'a', createdAt: t0));
      await repo.upsert(fakeTask(
        id: 'b',
        createdAt: t0.add(const Duration(hours: 1)),
        status: DownloadStatus.completed,
        filePath: '/x/b.mp4',
      ));

      final all = await repo.getAll();
      expect(all.map((t) => t.id), ['b', 'a']);
      expect((await repo.getAll(statuses: {DownloadStatus.queued})).map((t) => t.id), ['a']);
      expect((await repo.history()).single.id, 'b');
      expect(await repo.deleteByStatuses({DownloadStatus.completed}), 1);
    });
  });

  group('SqliteSettingsRepository', () {
    test('defaults when empty, persists and emits changes', () async {
      final repo = SqliteSettingsRepository(db);
      expect(await repo.load(), const AppSettings());

      final emitted = expectLater(repo.watch(), emits(isA<AppSettings>()));
      const next = AppSettings(themeMode: AppThemeMode.dark, maxConcurrentDownloads: 3);
      await repo.save(next);
      await emitted;
      expect(await repo.load(), next);
    });
  });
}