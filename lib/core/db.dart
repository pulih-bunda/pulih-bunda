import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDb {
  static Database? _db;

  static Future<Database> get() async {
    final existing = _db;
    if (existing != null) return existing;
    final path = p.join(await getDatabasesPath(), 'pulih_bunda.db');
    // TODO(security): enkripsi dengan SQLCipher sesuai M6/R03.
    final db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, v) async {
        await db.execute('''
CREATE TABLE immunization_schedule(
  id TEXT PRIMARY KEY,
  childId TEXT NOT NULL,
  namaImunisasi TEXT NOT NULL,
  usiaRekomendasi INTEGER NOT NULL,
  tanggalJadwal TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'belum' CHECK(status IN ('belum','menunggu','sudah')),
  tanggalDiberikan TEXT,
  tempat TEXT,
  tersinkron INTEGER NOT NULL DEFAULT 0,
  sumberRujukan TEXT NOT NULL
)''');
        await db.execute('''
CREATE TABLE mood_entries(
  id TEXT PRIMARY KEY,
  tanggal TEXT NOT NULL,
  moodLevel TEXT NOT NULL CHECK(moodLevel IN ('sedih','cemas','biasa','baik','senang')),
  catatan TEXT,
  tersinkron INTEGER NOT NULL DEFAULT 0
)''');
      },
    );
    _db = db;
    return db;
  }
}
