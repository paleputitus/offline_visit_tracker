import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:offline_visit_tracker/data/sync_service.dart';
import 'package:offline_visit_tracker/data/visit_database.dart';
import 'package:offline_visit_tracker/data/visit_repository.dart';
import 'package:offline_visit_tracker/models/visit.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory directory;
  late VisitDatabase database;
  late VisitRepository repository;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('visit_test_');
    database = VisitDatabase(
      factory: databaseFactoryFfi,
      databasePath: path.join(directory.path, 'visits.db'),
    );
    repository = VisitRepository(database);
  });

  tearDown(() async {
    await database.close();
    await directory.delete(recursive: true);
  });

  Visit sample({int attempts = 0}) => Visit(
    id: 'visit-1',
    shopName: 'Corner Shop',
    outcome: 'Visited',
    notes: 'Checked in',
    createdAt: DateTime(2026, 12, 18, 10),
    attempts: attempts,
  );

  test('visits survive closing and reopening the database', () async {
    await repository.insert(sample());
    await database.close();
    final visits = await repository.all();
    expect(visits, hasLength(1));
    expect(visits.single.shopName, 'Corner Shop');
    expect(visits.single.status, SyncStatus.pending);
  });

  test('failure metadata and synced status persist', () async {
    await repository.insert(sample());
    final next = DateTime(2026, 12, 18, 10, 1);
    await repository.recordFailure('visit-1', 1, next);
    await database.close();
    final pending = (await repository.pending()).single;
    expect(pending.attempts, 1);
    expect(pending.nextAttemptAt, next);
    await repository.markSynced(pending.id);
    expect(await repository.pending(), isEmpty);
    expect((await repository.all()).single.status, SyncStatus.synced);
  });

  test('fake server accepts an ID once even after a repeated send', () async {
    final service = FakeSyncService(database);
    await expectLater(service.send(sample()), throwsException);
    await service.send(sample(attempts: 1));
    await database.close();
    // A stale client may resend after acceptance but before saving its status.
    await service.send(sample());
    final db = await database.open();
    expect(await db.query('sync_receipts'), hasLength(1));
  });
}
