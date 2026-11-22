import '../../core/db.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/sim.dart';

enum SubmitStatus { success, queued, timeout, conflict, error }

class SubmitResult {
  const SubmitResult(this.status, {this.serverDate, this.serverPlace});
  final SubmitStatus status;
  final String? serverDate;
  final String? serverPlace;
}

/// Repository: SQLite lebih dulu (offline-first), lalu "server" simulasi.
/// TODO(api): ganti _send dan checkStatus dengan PATCH/GET
/// /api/immunization-schedule sesuai kontrak M2.
class ImmunizationRepository {
  static const _table = 'immunization_schedule';
  static const _source = 'Kemenkes / IDAI (data dummy)';
  static const _vaccines = <(int, String)>[
    (0, 'HB-0'),
    (1, 'BCG, Polio 1'),
    (2, 'DPT-HB-Hib 1, Polio 2'),
    (3, 'DPT-HB-Hib 2, Polio 3'),
    (4, 'DPT-HB-Hib 3, Polio 4'),
  ];

  final Map<String, Map<String, String>> _server = {};

  Future<List<Immunization>> list() async {
    final db = await AppDb.get();
    final rows = await db.query(_table, orderBy: 'usiaRekomendasi ASC');
    return rows.map(Immunization.fromMap).toList();
  }

  Future<Immunization?> byId(String id) async {
    final db = await AppDb.get();
    final rows = await db.query(_table, where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Immunization.fromMap(rows.first);
  }

  Future<void> regenerate(String childId, DateTime birth) async {
    final db = await AppDb.get();
    _server.clear();
    await db.delete(_table);
    final batch = db.batch();
    for (final v in _vaccines) {
      final due = addMonths(dateOnly(birth), v.$1);
      final seededDone = v.$1 == 0; // data awal dummy: HB-0 sudah diberikan
      batch.insert(_table, {
        'id': '$childId-imun-${v.$1}',
        'childId': childId,
        'namaImunisasi': v.$2,
        'usiaRekomendasi': v.$1,
        'tanggalJadwal': isoDate(due),
        'status': seededDone ? 'sudah' : 'belum',
        'tanggalDiberikan': seededDone ? isoDate(due) : null,
        'tempat': seededDone ? 'Fasilitas kesehatan (data awal)' : null,
        'tersinkron': seededDone ? 1 : 0,
        'sumberRujukan': _source,
      });
    }
    await batch.commit(noResult: true);
  }

  Future<SubmitResult> mark(String id, DateTime date, String place) async {
    final db = await AppDb.get();
    // Simpan draf lokal dulu agar data aman walau koneksi putus.
    await db.update(
      _table,
      {'status': 'menunggu', 'tanggalDiberikan': isoDate(date), 'tempat': place, 'tersinkron': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
    return _send(id, date, place);
  }

  Future<SubmitResult> resend(String id) async {
    final item = await byId(id);
    if (item == null || item.givenDate == null) return const SubmitResult(SubmitStatus.error);
    return _send(id, parseIso(item.givenDate!), item.place ?? '');
  }

  Future<SubmitResult> _send(String id, DateTime date, String place) async {
    switch (SimServer.mode) {
      case SimMode.offline:
        return const SubmitResult(SubmitStatus.queued);
      case SimMode.timeout:
        await Future.delayed(const Duration(seconds: 3));
        // Server sebenarnya memproses, tetapi balasan tidak sampai ke HP.
        _server[id] = {'date': isoDate(date), 'place': place};
        return const SubmitResult(SubmitStatus.timeout);
      case SimMode.conflict:
        await Future.delayed(const Duration(seconds: 1));
        return SubmitResult(
          SubmitStatus.conflict,
          serverDate: isoDate(date.subtract(const Duration(days: 1))),
          serverPlace: 'Puskesmas Melati',
        );
      case SimMode.error:
        await Future.delayed(const Duration(seconds: 1));
        return const SubmitResult(SubmitStatus.error);
      case SimMode.normal:
        await Future.delayed(const Duration(seconds: 1));
        _server[id] = {'date': isoDate(date), 'place': place};
        await _applyServer(id, isoDate(date), place);
        return const SubmitResult(SubmitStatus.success);
    }
  }

  /// Setara GET jadwal setelah timeout. Mengembalikan true bila server sudah mencatat Sudah.
  Future<bool> checkStatus(String id) async {
    await Future.delayed(const Duration(seconds: 2));
    if (SimServer.mode == SimMode.offline) return false;
    final s = _server[id];
    if (s == null) return false;
    await _applyServer(id, s['date']!, s['place']!);
    return true;
  }

  Future<void> acceptServer(String id, String date, String place) async {
    _server[id] = {'date': date, 'place': place};
    await _applyServer(id, date, place);
  }

  Future<void> _applyServer(String id, String date, String place) async {
    final db = await AppDb.get();
    await db.update(
      _table,
      {'status': 'sudah', 'tanggalDiberikan': date, 'tempat': place, 'tersinkron': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
