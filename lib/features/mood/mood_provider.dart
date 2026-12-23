import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../core/db.dart';
import '../../core/format.dart';
import '../sync/sync_service.dart';

/// Label tampilan -> nilai enum.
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
  MoodProvider() {
    SyncService.instance.addListener(_onSync);
  }

  String? selected;
  List<MoodEntry> entries = [];
  DateTime? _lastSeenSync;

  @override
  void dispose() {
    SyncService.instance.removeListener(_onSync);
    super.dispose();
  }

  void _onSync() {
    final sync = SyncService.instance;
    if (!sync.hasSession) {
      _lastSeenSync = null;
      selected = null;
      entries = [];
      return;
    }
    final last = sync.lastSyncedAt;
    if (last == null || last == _lastSeenSync) return;
    _lastSeenSync = last;
    unawaited(load());
  }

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

  /// Offline-first: simpan lokal dulu dengan UUID, lalu sinkron ke Supabase.
  Future<bool> save(String note) async {
    final level = selected;
    if (level == null) return false;
    final db = await AppDb.get();
    await db.insert('mood_entries', {
      'id': const Uuid().v4(),
      'tanggal': isoDate(DateTime.now()),
      'moodLevel': level,
      'catatan': note.trim(),
      'tersinkron': 0,
      'updated_at': isoNow(),
    });
    selected = null;
    await load();
    final ok = await SyncService.instance.sync();
    await load();
    return ok;
  }
}
