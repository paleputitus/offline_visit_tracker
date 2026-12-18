import '../models/visit.dart';
import 'visit_database.dart';

abstract interface class SyncService {
  Future<void> send(Visit visit);
}

/// A local stand-in for a server that accepts each visit ID only once.
class FakeSyncService implements SyncService {
  const FakeSyncService(this.database);

  final VisitDatabase database;

  @override
  Future<void> send(Visit visit) async {
    final db = await database.open();
    await db.transaction((transaction) async {
      final receipts = await transaction.query(
        'sync_receipts',
        where: 'id = ?',
        whereArgs: [visit.id],
        limit: 1,
      );
      if (receipts.isNotEmpty) return;

      // Fail the first attempt to make retry behavior easy to demonstrate.
      if (visit.attempts == 0) {
        throw Exception('Simulated temporary server failure');
      }
      await transaction.insert('sync_receipts', {'id': visit.id});
    });
  }
}
