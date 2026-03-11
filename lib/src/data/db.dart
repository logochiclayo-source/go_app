import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'migrations.dart';

class GoDb {
  static Database? _db;

  static Future<Database> instance() async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'go.db');

    _db = await openDatabase(
      path,
      version: kDbVersion,
      onCreate: (db, version) async {
        await createV1(db);
        // Al crear por primera vez, aplicamos también los cambios de v2 y v3
        await migrateToV2(db);
        await migrateToV3(db);
      },
      onUpgrade: (db, oldV, newV) async {
        if (oldV < 2) await migrateToV2(db);
        if (oldV < 3) await migrateToV3(db);
      },
    );
    return _db!;
  }
}