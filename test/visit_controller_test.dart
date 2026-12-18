import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:offline_visit_tracker/controllers/visit_controller.dart';
import 'package:offline_visit_tracker/data/internet_monitor.dart';
import 'package:offline_visit_tracker/data/sync_service.dart';
import 'package:offline_visit_tracker/data/visit_database.dart';
import 'package:offline_visit_tracker/data/visit_repository.dart';
import 'package:offline_visit_tracker/models/visit.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class TestInternetMonitor implements InternetMonitor {
  final events = StreamController<bool>.broadcast();
  @override
  Stream<bool> get changes => events.stream;
}

class TestSyncService implements SyncService {
  int calls = 0;
  bool fail = true;
  Completer<void>? gate;

  @override
  Future<void> send(Visit visit) async {
    calls++;
    await gate?.future;
    if (fail) throw Exception('Temporary failure');
  }
}

void main() {
  late Directory directory;
  late VisitDatabase database;
  late VisitRepository repository;
  late TestInternetMonitor monitor;
  late TestSyncService service;
  late VisitController controller;
  var now = DateTime(2026, 12, 18, 10);

  setUpAll(sqfliteFfiInit);
  setUp(() async {
    now = DateTime(2026, 12, 18, 10);
    directory = await Directory.systemTemp.createTemp('controller_test_');
    database = VisitDatabase(
      factory: databaseFactoryFfi,
      databasePath: path.join(directory.path, 'visits.db'),
    );
    repository = VisitRepository(database);
    monitor = TestInternetMonitor();
    service = TestSyncService();
    controller = VisitController(
      repository: repository,
      syncService: service,
      internetMonitor: monitor,
      clock: () => now,
    );
    await controller.start();
  });

  tearDown(() async {
    controller.dispose();
    await monitor.events.close();
    await database.close();
    await directory.delete(recursive: true);
  });

  Future<void> waitFor(bool Function() condition) async {
    for (var i = 0; i < 200 && !condition(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(condition(), isTrue);
  }

  test('offline save retries on reconnection after a failure', () async {
    await controller.addVisit('  Shop  ', 'Visited', ' Notes ');
    expect(controller.todayVisits.single.shopName, 'Shop');
    expect(service.calls, 0);
    monitor.events.add(true);
    await waitFor(() => controller.todayVisits.single.attempts == 1);
    expect(controller.todayVisits.single.status, SyncStatus.pending);
    await controller.sync();
    expect(service.calls, 1); // Backoff is respected.
    monitor.events.add(false);
    await waitFor(() => !controller.online);
    service.fail = false;
    monitor.events.add(true);
    await waitFor(
      () => controller.todayVisits.single.status == SyncStatus.synced,
    );
    expect(service.calls, 2);
  });

  test('overlapping sync requests do not send the same visit twice', () async {
    service.fail = false;
    service.gate = Completer<void>();
    await controller.addVisit('Shop', 'Visited', '');
    monitor.events.add(true);
    await waitFor(() => service.calls == 1);
    final retry = controller.sync(force: true);
    service.gate!.complete();
    await retry;
    await waitFor(() => !controller.syncing);
    expect(service.calls, 1);
    expect(controller.todayVisits.single.status, SyncStatus.synced);
  });

  test(
    'today filters by local date while older visits remain pending',
    () async {
      await controller.addVisit('Yesterday', 'Visited', '');
      now = now.add(const Duration(days: 1));
      await controller.addVisit('Today', 'Visited', '');
      expect(controller.todayVisits.map((v) => v.shopName), ['Today']);
      expect(controller.pendingCount, 2);
    },
  );
}
