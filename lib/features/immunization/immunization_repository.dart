import '../../core/db.dart';
import '../../core/format.dart';
import '../../core/models.dart';

/// Akses jadwal imunisasi lokal. Sumber jadwal: tabel master hasil sinkron dari
/// Supabase (`immunization_master`), bukan data dummy di kode.
class ImmunizationRepository {
  static const _table = 'immunization_schedule';

  Future<List<Immunization>> list() async {
    final db = await AppDb.get();
    final rows = await db.query(_table, orderBy: 'usiaRekomendasi ASC, rowid ASC');
    return rows.map(Immunization.fromMap).toList();
  }

  Future<Immunization?> byId(String id) async {
    final db = await AppDb.get();
    final rows = await db.query(_table, where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Immunization.fromMap(rows.first);
  }

  Future<List<Map<String, Object?>>> _masterRows() async {
    final db = await AppDb.get();
    final rows = await db.query('immunization_master', orderBy: 'urutan ASC');
    return rows.map((e) => Map<String, Object?>.from(e)).toList();
  }

  /// Buat jadwal dari master bila belum ada; perbarui tanggal jadwal yang belum
  /// selesai bila tanggal lahir berubah. Tidak ada jadwal yang otomatis selesai.
  Future<void> setupForChild(String childId, DateTime birth) async {
    final db = await AppDb.get();
    final master = await _masterRows();
    if (master.isEmpty) return;
    final existing = await db.query(_table, where: 'childId = ?', whereArgs: [childId]);
    final now = isoNow();
    if (existing.isEmpty) {
      final rows = buildImmunizationRows(
        childId: childId,
        birth: birth,
        master: master,
        nowIso: now,
      );
      final batch = db.batch();
      for (final r in rows) {
        batch.insert(_table, r);
      }
      await batch.commit(noResult: true);
      return;
    }
    final batch = db.batch();
    for (final r in existing) {
      if (r['status'] == 'sudah') continue;
      final months = (r['usiaRekomendasi'] as int?) ?? 0;
      final due = isoDate(addMonths(dateOnly(birth), months));
      if (r['tanggalJadwal'] != due) {
        batch.update(
          _table,
          {'tanggalJadwal': due, 'updated_at': now, 'tersinkron': 0},
          where: 'id = ?',
          whereArgs: [r['id']],
        );
      }
    }
    await batch.commit(noResult: true);
  }

  Future<void> markDone(String id, DateTime date, String place) async {
    final db = await AppDb.get();
    await db.update(
      _table,
      {
        'status': 'sudah',
        'tanggalDiberikan': isoDate(date),
        'tempat': place,
        'tersinkron': 0,
        'updated_at': isoNow(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> setReminder(bool on) async {
    final db = await AppDb.get();
    final rows = await db.query('profiles', limit: 1);
    if (rows.isEmpty) return;
    await db.update(
      'profiles',
      {'reminder_on': on ? 1 : 0, 'updated_at': isoNow(), 'tersinkron': 0},
      where: 'id = ?',
      whereArgs: [rows.first['id']],
    );
  }
}
