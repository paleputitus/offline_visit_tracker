import '../models/visit.dart';
import 'visit_database.dart';

class VisitRepository {
  const VisitRepository(this.database);

  final VisitDatabase database;

  Future<void> insert(Visit visit) async {
    final db = await database.open();
    await db.insert('visits', visit.toMap());
  }

  Future<List<Visit>> all() async {
    final db = await database.open();
    final rows = await db.query('visits', orderBy: 'created_at DESC');
    return rows.map(Visit.fromMap).toList();
  }

  Future<List<Visit>> pending() async {
    final db = await database.open();
    final rows = await db.query(
      'visits',
      where: 'status = ?',
      whereArgs: [SyncStatus.pending.name],
      orderBy: 'created_at ASC',
    );
    return rows.map(Visit.fromMap).toList();
  }

  Future<void> markSynced(String id) async {
    final db = await database.open();
    await db.update(
      'visits',
      {'status': SyncStatus.synced.name, 'next_attempt_at': null},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> recordFailure(
    String id,
    int attempts,
    DateTime nextAttempt,
  ) async {
    final db = await database.open();
    await db.update(
      'visits',
      {
        'attempts': attempts,
        'next_attempt_at': nextAttempt.millisecondsSinceEpoch,
      },
      where: 'id = ? AND status = ?',
      whereArgs: [id, SyncStatus.pending.name],
    );
  }
}
