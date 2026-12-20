import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart';

/// SQLite lokal terenkripsi SQLCipher. Kunci acak disimpan di secure storage.
class AppDb {
  static const _schemaVersion = 2;
  static const _keyStorage = 'pb_db_key';
  static Database? _db;
  static Future<Database>? _opening;

  static Future<String> _dbKey() async {
    const storage = FlutterSecureStorage();
    final existing = await storage.read(key: _keyStorage);
    if (existing != null && existing.isNotEmpty) return existing;
    final rnd = Random.secure();
    final bytes = List<int>.generate(32, (_) => rnd.nextInt(256));
    final key = base64UrlEncode(bytes);
    await storage.write(key: _keyStorage, value: key);
    return key;
  }

  /// Hapus DB plaintext versi prototype lama agar bisa dibuka sebagai DB terenkripsi.
  static Future<void> _dropLegacyPlaintext(String path) async {
    final f = File(path);
    if (!await f.exists()) return;
    try {
      final raf = await f.open(mode: FileMode.read);
      final head = await raf.read(16);
      await raf.close();
      final header = String.fromCharCodes(head);
      if (header == 'SQLite format 3\u0000') {
        for (final suffix in ['', '-journal', '-wal', '-shm']) {
          final side = File('$path$suffix');
          if (await side.exists()) await side.delete();
        }
      }
    } catch (_) {
      // Biarkan openDatabase yang melaporkan bila file bermasalah.
    }
  }

  static Future<Database> get() {
    final existing = _db;
    if (existing != null) return Future.value(existing);
    return _opening ??= _open().whenComplete(() => _opening = null);
  }

  static Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'pulih_bunda.db');
    await _dropLegacyPlaintext(path);
    final db = await openDatabase(
      path,
      password: await _dbKey(),
      version: _schemaVersion,
      onCreate: (db, v) async {
        for (final sql in _createStatements) {
          await db.execute(sql);
        }
      },
      onUpgrade: (db, oldV, newV) async {
        // Belum ada rilis sebelumnya; mulai ulang skema lokal.
        for (final t in _allTables) {
          await db.execute('DROP TABLE IF EXISTS $t');
        }
        for (final sql in _createStatements) {
          await db.execute(sql);
        }
      },
    );
    _db = db;
    return db;
  }

  /// Hapus seluruh data milik pengguna (dipakai saat logout / hapus akun).
  /// Cache konten master tetap disimpan agar bisa dibaca offline.
  static Future<void> wipeUserData() async {
    final db = await get();
    for (final t in _userTables) {
      await db.delete(t);
    }
  }

  static Future<void> wipeAll() async {
    final db = await get();
    for (final t in _allTables) {
      await db.delete(t);
    }
  }

  static Future<void> close() async {
    await _opening;
    final db = _db;
    _db = null;
    await db?.close();
  }

  static const _userTables = [
    'profiles',
    'children',
    'mood_entries',
    'immunization_schedule',
    'stimulation_progress',
    'partner_checklist_progress',
    'milestone_logs',
  ];

  static const _allTables = [
    ..._userTables,
    'immunization_master',
    'articles',
    'stimulation_items',
    'checklist_items',
    'settings',
  ];

  static const _createStatements = [
    '''
CREATE TABLE profiles(
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  role TEXT NOT NULL CHECK(role IN ('ibu','suami')),
  reminder_on INTEGER NOT NULL DEFAULT 1,
  updated_at TEXT NOT NULL,
  tersinkron INTEGER NOT NULL DEFAULT 0
)''',
    '''
CREATE TABLE children(
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  birth_date TEXT NOT NULL,
  gender TEXT NOT NULL CHECK(gender IN ('laki-laki','perempuan')),
  updated_at TEXT NOT NULL,
  tersinkron INTEGER NOT NULL DEFAULT 0
)''',
    '''
CREATE TABLE mood_entries(
  id TEXT PRIMARY KEY,
  tanggal TEXT NOT NULL,
  moodLevel TEXT NOT NULL CHECK(moodLevel IN ('sedih','cemas','biasa','baik','senang')),
  catatan TEXT,
  tersinkron INTEGER NOT NULL DEFAULT 0,
  updated_at TEXT NOT NULL
)''',
    '''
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
  sumberRujukan TEXT NOT NULL,
  updated_at TEXT NOT NULL
)''',
    '''
CREATE TABLE stimulation_progress(
  id TEXT PRIMARY KEY,
  child_id TEXT NOT NULL,
  item_id TEXT NOT NULL,
  age_group TEXT NOT NULL,
  done INTEGER NOT NULL DEFAULT 0,
  updated_at TEXT NOT NULL,
  tersinkron INTEGER NOT NULL DEFAULT 0
)''',
    '''
CREATE TABLE partner_checklist_progress(
  id TEXT PRIMARY KEY,
  item_id TEXT NOT NULL,
  done INTEGER NOT NULL DEFAULT 0,
  updated_at TEXT NOT NULL,
  tersinkron INTEGER NOT NULL DEFAULT 0
)''',
    '''
CREATE TABLE milestone_logs(
  id TEXT PRIMARY KEY,
  child_id TEXT NOT NULL,
  age_group TEXT NOT NULL,
  summary TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  tersinkron INTEGER NOT NULL DEFAULT 0
)''',
    '''
CREATE TABLE immunization_master(
  id TEXT PRIMARY KEY,
  nama_imunisasi TEXT NOT NULL,
  usia_rekomendasi INTEGER NOT NULL,
  urutan INTEGER NOT NULL,
  sumber_rujukan TEXT NOT NULL
)''',
    '''
CREATE TABLE articles(
  id TEXT PRIMARY KEY,
  category TEXT NOT NULL,
  title TEXT NOT NULL,
  subtitle TEXT NOT NULL,
  icon TEXT NOT NULL,
  alert_text TEXT NOT NULL,
  sections TEXT NOT NULL,
  sort_order INTEGER NOT NULL
)''',
    '''
CREATE TABLE stimulation_items(
  id TEXT PRIMARY KEY,
  age_group TEXT NOT NULL,
  title TEXT NOT NULL,
  icon TEXT NOT NULL,
  sort_order INTEGER NOT NULL
)''',
    '''
CREATE TABLE checklist_items(
  id TEXT PRIMARY KEY,
  section TEXT NOT NULL,
  title TEXT NOT NULL,
  sort_order INTEGER NOT NULL
)''',
    '''
CREATE TABLE settings(
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
)''',
  ];
}
