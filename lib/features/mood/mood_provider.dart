import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../core/db.dart';
import '../../core/format.dart';
import '../../core/sim.dart';

/// Label tampilan -> nilai enum M2.
/// TODO(design): konfirmasi pemetaan "Tenang" = 'baik'.
const moodOptions = <(String, String)>[
  ('Senang', 'senang'),
  ('Tenang', 'baik'),
  ('Biasa', 'biasa'),
  ('Cemas', 'cemas'),
  ('Sedih', 'sedih'),
];

String moodLabel(String level) {
  for (final m in moodOptions) {
    if (m.$2 == level) return m.$1;
  }
  return level;
}

class MoodEntry {
  MoodEntry(this.id, this.date, this.level, this.note, this.synced);
  final String id;
  final String date;
  final String level;
  final String note;
  final bool synced;
}

class MoodProvider extends ChangeNotifier {
  String? selected;
  List<MoodEntry> entries = [];

  void select(String? level) {
    selected = level;
    notifyListeners();
  }

  Future<void> load() async {
    final db = await AppDb.get();
    final rows = await db.query('mood_entries', orderBy: 'tanggal DESC, rowid DESC', limit: 20);
    entries = rows
        .map((r) => MoodEntry(
              r['id'] as String,
              r['tanggal'] as String,
              r['moodLevel'] as String,
              (r['catatan'] as String?) ?? '',
              (r['tersinkron'] as int) == 1,
            ))
        .toList();
    notifyListeners();
  }

  /// Offline-first: simpan lokal dulu dengan UUID, sinkron belakangan.
  Future<void> save(String note) async {
    final level = selected;
    if (level == null) return;
    final db = await AppDb.get();
    await db.insert('mood_entries', {
      'id': const Uuid().v4(),
      'tanggal': isoDate(DateTime.now()),
      'moodLevel': level,
      'catatan': note.trim(),
      'tersinkron': 0,
    });
    selected = null;
    await load();
    sync();
  }

  /// Simulasi POST /api/mood-entries. Entri ditandai tersinkron hanya setelah sukses.
  Future<void> sync() async {
    if (SimServer.mode == SimMode.offline) return;
    await Future.delayed(const Duration(seconds: 1));
    final db = await AppDb.get();
    await db.update('mood_entries', {'tersinkron': 1}, where: 'tersinkron = 0');
    await load();
  }
}
