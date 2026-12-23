import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/db.dart';
import '../../core/format.dart';

/// Sinkronisasi offline-first: SQLite lokal <-> Supabase.
/// Aturan konflik: last-write-wins berdasarkan `updated_at` (UTC).
class SyncService extends ChangeNotifier {
  SyncService._();
  static final SyncService instance = SyncService._();

  bool syncing = false;
  DateTime? lastSyncedAt;
  String? lastError;

  Future<bool>? _active;
  bool _pending = false;
  int _epoch = 0;

  bool get hasSession => Supabase.instance.client.auth.currentUser != null;

  /// Dipanggil saat logout agar status sinkron tidak menempel ke user berikutnya.
  void reset() {
    _epoch++;
    lastSyncedAt = null;
    lastError = null;
    syncing = false;
    notifyListeners();
  }

  Future<bool> sync() {
    final running = _active;
    if (running != null) {
      _pending = true;
      return running;
    }
    final f = _runLoop();
    _active = f;
    f.whenComplete(() {
      if (identical(_active, f)) _active = null;
    });
    return f;
  }

  Future<bool> _runLoop() async {
    var ok = false;
    do {
      _pending = false;
      ok = await _syncOnce();
    } while (_pending && hasSession);
    return ok;
  }

  Future<bool> _syncOnce() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return false;
    final epoch = _epoch;
    if (epoch != _epoch) return false;
    syncing = true;
    lastError = null;
    notifyListeners();
    try {
      final uid = user.id;
      final db = await AppDb.get();

      await _pullProfiles(db, client, uid);
      await _pullChildren(db, client, uid);
      await _pullMood(db, client, uid);
      await _pullImmunization(db, client, uid);
      await _pullStimulationProgress(db, client, uid);
      await _pullPartnerProgress(db, client, uid);
      await _pullMilestones(db, client, uid);
      await _pullMaster(db, client);

      await _pushChildren(db, client, uid);
      await _pushProfiles(db, client, uid);
      await _pushMood(db, client, uid);
      await _pushImmunization(db, client, uid);
      await _pushStimulationProgress(db, client, uid);
      await _pushPartnerProgress(db, client, uid);
      await _pushMilestones(db, client, uid);

      if (epoch == _epoch) {
        lastSyncedAt = DateTime.now();
        lastError = null;
      }
      return true;
    } catch (e) {
      if (epoch == _epoch) lastError = friendlySyncError(e);
      return false;
    } finally {
      if (epoch == _epoch) syncing = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------- pull

  Future<void> _pullProfiles(Database db, SupabaseClient client, String uid) async {
    final rows = await client.from('profiles').select().eq('id', uid);
    for (final r in rows) {
      await _mergeRow(
        db,
        table: 'profiles',
        id: r['id'] as String,
        remoteUpdated: r['updated_at']?.toString(),
        toLocal: (ts) => {
          'id': r['id'],
          'name': (r['name'] as String?) ?? '',
          'role': (r['role'] as String?) ?? 'ibu',
          'reminder_on': (r['reminder_on'] == false) ? 0 : 1,
          'updated_at': ts,
          'tersinkron': 1,
        },
      );
    }
  }

  Future<void> _pullChildren(Database db, SupabaseClient client, String uid) async {
    final rows = await client.from('children').select().eq('user_id', uid);
    for (final r in rows) {
      await _mergeRow(
        db,
        table: 'children',
        id: r['id'] as String,
        remoteUpdated: r['updated_at']?.toString(),
        toLocal: (ts) => {
          'id': r['id'],
          'name': (r['name'] as String?) ?? '',
          'birth_date': (r['birth_date'] as String?) ?? '',
          'gender': (r['gender'] as String?) ?? 'perempuan',
          'updated_at': ts,
          'tersinkron': 1,
        },
      );
    }
  }

  Future<void> _pullMood(Database db, SupabaseClient client, String uid) async {
    final rows = await client.from('mood_entries').select().eq('user_id', uid);
    for (final r in rows) {
      await _mergeRow(
        db,
        table: 'mood_entries',
        id: r['id'] as String,
        remoteUpdated: r['updated_at']?.toString(),
        toLocal: (ts) => {
          'id': r['id'],
          'tanggal': (r['tanggal'] as String?) ?? '',
          'moodLevel': (r['mood_level'] as String?) ?? 'biasa',
          'catatan': r['catatan'] as String?,
          'tersinkron': 1,
          'updated_at': ts,
        },
      );
    }
  }

  Future<void> _pullImmunization(Database db, SupabaseClient client, String uid) async {
    final rows = await client.from('immunization_schedule').select().eq('user_id', uid);
    for (final r in rows) {
      await _mergeRow(
        db,
        table: 'immunization_schedule',
        id: r['id'] as String,
        remoteUpdated: r['updated_at']?.toString(),
        toLocal: (ts) => {
          'id': r['id'],
          'childId': (r['child_id'] as String?) ?? '',
          'namaImunisasi': (r['nama_imunisasi'] as String?) ?? '',
          'usiaRekomendasi': (r['usia_rekomendasi'] as num?)?.toInt() ?? 0,
          'tanggalJadwal': (r['tanggal_jadwal'] as String?) ?? '',
          'status': (r['status'] as String?) ?? 'belum',
          'tanggalDiberikan': r['tanggal_diberikan'] as String?,
          'tempat': r['tempat'] as String?,
          'tersinkron': 1,
          'sumberRujukan': (r['sumber_rujukan'] as String?) ?? '',
          'updated_at': ts,
        },
      );
    }
  }

  Future<void> _pullStimulationProgress(Database db, SupabaseClient client, String uid) async {
    final rows = await client.from('stimulation_progress').select().eq('user_id', uid);
    for (final r in rows) {
      await _mergeRow(
        db,
        table: 'stimulation_progress',
        id: r['id'] as String,
        remoteUpdated: r['updated_at']?.toString(),
        toLocal: (ts) => {
          'id': r['id'],
          'child_id': (r['child_id'] as String?) ?? '',
          'item_id': (r['item_id'] as String?) ?? '',
          'age_group': (r['age_group'] as String?) ?? '',
          'done': (r['done'] == true) ? 1 : 0,
          'updated_at': ts,
          'tersinkron': 1,
        },
      );
    }
  }

  Future<void> _pullPartnerProgress(Database db, SupabaseClient client, String uid) async {
    final rows = await client.from('partner_checklist_progress').select().eq('user_id', uid);
    for (final r in rows) {
      await _mergeRow(
        db,
        table: 'partner_checklist_progress',
        id: r['id'] as String,
        remoteUpdated: r['updated_at']?.toString(),
        toLocal: (ts) => {
          'id': r['id'],
          'item_id': (r['item_id'] as String?) ?? '',
          'done': (r['done'] == true) ? 1 : 0,
          'updated_at': ts,
          'tersinkron': 1,
        },
      );
    }
  }

  Future<void> _pullMilestones(Database db, SupabaseClient client, String uid) async {
    final rows = await client.from('milestone_logs').select().eq('user_id', uid);
    for (final r in rows) {
      await _mergeRow(
        db,
        table: 'milestone_logs',
        id: r['id'] as String,
        remoteUpdated: r['updated_at']?.toString(),
        toLocal: (ts) => {
          'id': r['id'],
          'child_id': (r['child_id'] as String?) ?? '',
          'age_group': (r['age_group'] as String?) ?? '',
          'summary': (r['summary'] as String?) ?? '',
          'created_at': normIso(r['created_at']?.toString()),
          'updated_at': ts,
          'tersinkron': 1,
        },
      );
    }
  }

  /// Gabungkan satu baris cloud ke lokal. Jika lokal lebih baru & masih dirty, lokal dipertahankan.
  Future<void> _mergeRow(
    Database db, {
    required String table,
    required String id,
    required String? remoteUpdated,
    required Map<String, dynamic> Function(String updatedAt) toLocal,
  }) async {
    final remoteTs = normIso(remoteUpdated);
    final existing = await db.query(table, where: 'id = ?', whereArgs: [id], limit: 1);
    if (existing.isEmpty) {
      await db.insert(table, toLocal(remoteTs));
      return;
    }
    final local = Map<String, dynamic>.from(existing.first as Map);
    final localTs = normIso(local['updated_at'] as String?);
    final dirty = (local['tersinkron'] as int? ?? 0) == 0;
    if (dirty && localTs.compareTo(remoteTs) >= 0) return;
    await db.update(table, toLocal(remoteTs), where: 'id = ?', whereArgs: [id]);
  }

  // ---------------------------------------------------------------- push

  Future<List<Map<String, dynamic>>> _dirty(Database db, String table) async {
    final rows = await db.query(table, where: 'tersinkron = 0');
    return rows.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  @visibleForTesting
  Future<List<Map<String, dynamic>>> dirtyRows(Database db, String table) =>
      _dirty(db, table);

  Future<void> _markSynced(Database db, String table, List<String> ids) async {
    if (ids.isEmpty) return;
    final batch = db.batch();
    for (final id in ids) {
      batch.update(table, {'tersinkron': 1}, where: 'id = ?', whereArgs: [id]);
    }
    await batch.commit(noResult: true);
  }

  Future<void> _pushChildren(Database db, SupabaseClient client, String uid) async {
    final rows = await _dirty(db, 'children');
    if (rows.isEmpty) return;
    final payload = rows
        .map((r) => {
              'id': r['id'],
              'user_id': uid,
              'name': r['name'],
              'birth_date': r['birth_date'],
              'gender': r['gender'],
              'updated_at': r['updated_at'],
            })
        .toList();
    await client.from('children').upsert(payload, onConflict: 'id');
    await _markSynced(db, 'children', rows.map((r) => r['id'] as String).toList());
  }

  Future<void> _pushProfiles(Database db, SupabaseClient client, String uid) async {
    final rows = await _dirty(db, 'profiles');
    final own = rows.where((r) => r['id'] == uid).toList();
    if (own.isEmpty) return;
    final payload = own
        .map((r) => {
              'id': uid,
              'name': r['name'],
              'role': r['role'],
              'reminder_on': (r['reminder_on'] as int? ?? 1) == 1,
              'updated_at': r['updated_at'],
            })
        .toList();
    await client.from('profiles').upsert(payload, onConflict: 'id');
    await _markSynced(db, 'profiles', [uid]);
  }

  Future<void> _pushMood(Database db, SupabaseClient client, String uid) async {
    final rows = await _dirty(db, 'mood_entries');
    if (rows.isEmpty) return;
    final payload = rows
        .map((r) => {
              'id': r['id'],
              'user_id': uid,
              'tanggal': r['tanggal'],
              'mood_level': r['moodLevel'],
              'catatan': r['catatan'],
              'updated_at': r['updated_at'],
            })
        .toList();
    await client.from('mood_entries').upsert(payload, onConflict: 'id');
    await _markSynced(db, 'mood_entries', rows.map((r) => r['id'] as String).toList());
  }

  Future<void> _pushImmunization(Database db, SupabaseClient client, String uid) async {
    final rows = await _dirty(db, 'immunization_schedule');
    if (rows.isEmpty) return;
    final payload = rows
        .map((r) => {
              'id': r['id'],
              'user_id': uid,
              'child_id': r['childId'],
              'nama_imunisasi': r['namaImunisasi'],
              'usia_rekomendasi': r['usiaRekomendasi'],
              'tanggal_jadwal': r['tanggalJadwal'],
              'status': r['status'],
              'tanggal_diberikan': r['tanggalDiberikan'],
              'tempat': r['tempat'],
              'sumber_rujukan': r['sumberRujukan'],
              'updated_at': r['updated_at'],
            })
        .toList();
    await client.from('immunization_schedule').upsert(payload, onConflict: 'id');
    await _markSynced(db, 'immunization_schedule', rows.map((r) => r['id'] as String).toList());
  }

  Future<void> _pushStimulationProgress(Database db, SupabaseClient client, String uid) async {
    final rows = await _dirty(db, 'stimulation_progress');
    if (rows.isEmpty) return;
    final payload = rows
        .map((r) => {
              'id': r['id'],
              'user_id': uid,
              'child_id': r['child_id'],
              'item_id': r['item_id'],
              'age_group': r['age_group'],
              'done': (r['done'] as int? ?? 0) == 1,
              'updated_at': r['updated_at'],
            })
        .toList();
    await client.from('stimulation_progress').upsert(payload, onConflict: 'id');
    await _markSynced(db, 'stimulation_progress', rows.map((r) => r['id'] as String).toList());
  }

  Future<void> _pushPartnerProgress(Database db, SupabaseClient client, String uid) async {
    final rows = await _dirty(db, 'partner_checklist_progress');
    if (rows.isEmpty) return;
    final payload = rows
        .map((r) => {
              'id': r['id'],
              'user_id': uid,
              'item_id': r['item_id'],
              'done': (r['done'] as int? ?? 0) == 1,
              'updated_at': r['updated_at'],
            })
        .toList();
    await client.from('partner_checklist_progress').upsert(payload, onConflict: 'id');
    await _markSynced(db, 'partner_checklist_progress', rows.map((r) => r['id'] as String).toList());
  }

  Future<void> _pushMilestones(Database db, SupabaseClient client, String uid) async {
    final rows = await _dirty(db, 'milestone_logs');
    if (rows.isEmpty) return;
    final payload = rows
        .map((r) => {
              'id': r['id'],
              'user_id': uid,
              'child_id': r['child_id'],
              'age_group': r['age_group'],
              'summary': r['summary'],
              'created_at': r['created_at'],
              'updated_at': r['updated_at'],
            })
        .toList();
    await client.from('milestone_logs').upsert(payload, onConflict: 'id');
    await _markSynced(db, 'milestone_logs', rows.map((r) => r['id'] as String).toList());
  }

  // ---------------------------------------------------------------- master content

  Future<void> _pullMaster(Database db, SupabaseClient client) async {
    final imunisasi =
        await client.from('immunization_master').select().eq('published', true).order('urutan');
    final articles =
        await client.from('articles').select().eq('published', true).order('sort_order');
    final stimulasi =
        await client.from('stimulation_items').select().eq('published', true).order('sort_order');
    final checklist =
        await client.from('checklist_items').select().eq('published', true).order('sort_order');

    final batch = db.batch();
    batch.delete('immunization_master');
    for (final r in imunisasi) {
      batch.insert('immunization_master', {
        'id': r['id'],
        'nama_imunisasi': r['nama_imunisasi'],
        'usia_rekomendasi': (r['usia_rekomendasi'] as num?)?.toInt() ?? 0,
        'urutan': (r['urutan'] as num?)?.toInt() ?? 0,
        'sumber_rujukan': (r['sumber_rujukan'] as String?) ?? '',
      });
    }
    batch.delete('articles');
    for (final r in articles) {
      batch.insert('articles', {
        'id': r['id'],
        'category': r['category'],
        'title': r['title'],
        'subtitle': r['subtitle'],
        'icon': r['icon'],
        'alert_text': r['alert_text'],
        'sections': r['sections'] is String ? r['sections'] : jsonEncode(r['sections'] ?? []),
        'sort_order': (r['sort_order'] as num?)?.toInt() ?? 0,
      });
    }
    batch.delete('stimulation_items');
    for (final r in stimulasi) {
      batch.insert('stimulation_items', {
        'id': r['id'],
        'age_group': r['age_group'],
        'title': r['title'],
        'icon': r['icon'],
        'sort_order': (r['sort_order'] as num?)?.toInt() ?? 0,
      });
    }
    batch.delete('checklist_items');
    for (final r in checklist) {
      batch.insert('checklist_items', {
        'id': r['id'],
        'section': r['section'],
        'title': r['title'],
        'sort_order': (r['sort_order'] as num?)?.toInt() ?? 0,
      });
    }
    await batch.commit(noResult: true);
  }
}

String friendlySyncError(Object e) {
  final msg = e.toString();
  if (e is PostgrestException) {
    final low = msg.toLowerCase();
    if (e.code == '42P01' || e.code == 'PGRST205' || low.contains('could not find the table')) {
      return 'Tabel database belum dibuat. Jalankan supabase/schema.sql.';
    }
    if (e.code == '42501' || low.contains('row-level security')) {
      return 'Akses data ditolak aturan keamanan (RLS).';
    }
    return 'Gagal sinkron: ${e.message}';
  }
  if (e is AuthException) return e.message;
  if (msg.contains('SocketException') ||
      msg.contains('Failed host lookup') ||
      msg.contains('ClientException') ||
      msg.contains('Connection')) {
    return 'Tidak ada koneksi internet';
  }
  return 'Gagal sinkron: $msg';
}
