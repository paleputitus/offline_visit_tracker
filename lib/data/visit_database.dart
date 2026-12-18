import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

class VisitDatabase {
  VisitDatabase({DatabaseFactory? factory, this.databasePath})
    : _factory = factory ?? databaseFactory;

  final DatabaseFactory _factory;
  final String? databasePath;
  Database? _database;

  Future<Database> open() async {
    if (_database != null) return _database!;
    final directory = await _factory.getDatabasesPath();
    _database = await _factory.openDatabase(
      databasePath ?? path.join(directory, 'visits.db'),
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE visits (
              id TEXT PRIMARY KEY,
              shop_name TEXT NOT NULL,
              outcome TEXT NOT NULL,
              notes TEXT NOT NULL,
              created_at INTEGER NOT NULL,
              status TEXT NOT NULL,
              attempts INTEGER NOT NULL DEFAULT 0,
              next_attempt_at INTEGER
            )
          ''');
          // The local fake server records IDs it has already accepted.
          await db.execute('CREATE TABLE sync_receipts (id TEXT PRIMARY KEY)');
        },
      ),
    );
    return _database!;
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
