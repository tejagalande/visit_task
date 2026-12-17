import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/visit.dart';

/// Storage contract so sync logic can be tested with an in-memory fake.
abstract class VisitRepository {
  Future<void> insert(Visit v);
  Future<void> update(Visit v);
  Future<List<Visit>> today({DateTime? now});
  Future<List<Visit>> unsynced();
  Future<void> resetStaleSyncing();
}

class SqliteVisitRepository implements VisitRepository {
  Database? _db;

  Future<Database> get _database async => _db ??= await openDatabase(
        p.join(await getDatabasesPath(), 'visits.db'),
        version: 1,
        onCreate: (db, _) => db.execute('''
          CREATE TABLE visits(
            id TEXT PRIMARY KEY,
            shop_name TEXT NOT NULL,
            outcome TEXT NOT NULL,
            note TEXT,
            photo_path TEXT,
            created_at INTEGER NOT NULL,
            status TEXT NOT NULL,
            attempts INTEGER NOT NULL DEFAULT 0,
            last_error TEXT,
            next_retry_at INTEGER
          )'''),
      );

  @override
  Future<void> insert(Visit v) async => (await _database).insert('visits', v.toMap());

  @override
  Future<void> update(Visit v) async =>
      (await _database).update('visits', v.toMap(), where: 'id = ?', whereArgs: [v.id]);

  @override
  Future<List<Visit>> today({DateTime? now}) async {
    final n = now ?? DateTime.now();
    final start = DateTime(n.year, n.month, n.day);
    final end = start.add(const Duration(days: 1));
    final rows = await (await _database).query('visits',
        where: 'created_at >= ? AND created_at < ?',
        whereArgs: [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
        orderBy: 'created_at DESC');
    return rows.map(Visit.fromMap).toList();
  }

  @override
  Future<List<Visit>> unsynced() async {
    final rows = await (await _database).query('visits',
        where: "status != 'synced'", orderBy: 'created_at ASC');
    return rows.map(Visit.fromMap).toList();
  }

  @override
  Future<void> resetStaleSyncing() async => (await _database).update(
      'visits', {'status': 'pending'},
      where: "status = 'syncing'");
}
