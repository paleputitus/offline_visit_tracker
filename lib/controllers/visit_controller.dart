import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/internet_monitor.dart';
import '../data/sync_service.dart';
import '../data/visit_repository.dart';
import '../models/visit.dart';

class VisitController extends ChangeNotifier {
  VisitController({
    required this.repository,
    required this.syncService,
    required this.internetMonitor,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final VisitRepository repository;
  final SyncService syncService;
  final InternetMonitor internetMonitor;
  final DateTime Function() _clock;

  List<Visit> _visits = [];
  StreamSubscription<bool>? _connectionSubscription;
  Timer? _timer;
  Future<void>? _syncTask;
  bool _forceQueued = false;
  bool _disposed = false;
  int _loadVersion = 0;
  DateTime? _lastDay;

  bool online = false;
  bool loading = true;
  bool syncing = false;
  String? error;

  List<Visit> get todayVisits {
    final now = _clock();
    return _visits.where((visit) {
      final date = visit.createdAt.toLocal();
      return date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
    }).toList();
  }

  int get pendingCount =>
      _visits.where((v) => v.status == SyncStatus.pending).length;

  Future<void> start() async {
    _lastDay = _day(_clock());
    _connectionSubscription = internetMonitor.changes.listen(
      (connected) {
        final restored = connected && !online;
        online = connected;
        _notify();
        if (restored) unawaited(sync(force: true));
      },
      onError: (Object _) {
        online = false;
        _notify();
      },
    );
    // Only foreground work is scheduled. Pending work is resumed on next launch.
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      final day = _day(_clock());
      if (day != _lastDay) {
        _lastDay = day;
        _notify();
      }
      unawaited(sync());
    });
    await reload();
    loading = false;
    _notify();
  }

  DateTime _day(DateTime date) => DateTime(date.year, date.month, date.day);

  Future<void> reload() async {
    final version = ++_loadVersion;
    try {
      final visits = await repository.all();
      if (version != _loadVersion || _disposed) return;
      _visits = visits;
    } catch (_) {
      if (version == _loadVersion) error = 'Could not load saved visits.';
    }
    _notify();
  }

  Future<void> addVisit(String shopName, String outcome, String notes) async {
    final visit = Visit(
      id: const Uuid().v4(),
      shopName: shopName.trim(),
      outcome: outcome.trim(),
      notes: notes.trim(),
      createdAt: _clock(),
    );
    await repository.insert(visit);
    error = null;
    await reload();
    unawaited(sync());
  }

  /// A single in-flight sync prevents overlapping timers and button taps.
  Future<void> sync({bool force = false}) {
    if (_disposed || !online) return Future.value();
    if (_syncTask != null) {
      if (force) _forceQueued = true;
      return _syncTask!;
    }
    final task = _runSync(force);
    _syncTask = task;
    return task.whenComplete(() {
      _syncTask = null;
    });
  }

  Future<void> _runSync(bool force) async {
    syncing = true;
    _notify();
    try {
      do {
        _forceQueued = false;
        final visits = await repository.pending();
        for (final visit in visits) {
          if (!online || _disposed) break;
          final due = visit.nextAttemptAt;
          if (!force && due != null && due.isAfter(_clock())) continue;
          try {
            await syncService.send(visit);
            await repository.markSynced(visit.id);
          } catch (_) {
            final attempts = visit.attempts + 1;
            final seconds = math.min(300, 5 * (1 << math.min(attempts - 1, 6)));
            await repository.recordFailure(
              visit.id,
              attempts,
              _clock().add(Duration(seconds: seconds)),
            );
          }
        }
        force = _forceQueued;
      } while (force && online && !_disposed);
      error = null;
    } catch (_) {
      error =
          'Could not update synchronization. Will retry while the app is open.';
    } finally {
      await reload();
      syncing = false;
      _notify();
    }
  }

  void resume() {
    unawaited(reload());
    unawaited(sync(force: true));
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    unawaited(_connectionSubscription?.cancel());
    super.dispose();
  }
}
