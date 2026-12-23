import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/db.dart';
import '../../core/models.dart';
import '../../core/notifications.dart';
import '../sync/sync_service.dart';
import 'immunization_repository.dart';

enum SubmitStatus { success, queued, error }

class SubmitResult {
  const SubmitResult(this.status);
  final SubmitStatus status;
}

class ImmunizationProvider extends ChangeNotifier {
  ImmunizationProvider() {
    SyncService.instance.addListener(_onSync);
  }

  final ImmunizationRepository repo = ImmunizationRepository();
  List<Immunization> items = [];
  bool reminderOn = true;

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
      items = [];
      reminderOn = true;
      return;
    }
    final last = sync.lastSyncedAt;
    if (last == null || last == _lastSeenSync) return;
    _lastSeenSync = last;
    unawaited(_refreshLocal());
  }

  Future<void> load() async {
    final db = await AppDb.get();
    final profiles = await db.query('profiles', limit: 1);
    if (profiles.isNotEmpty) {
      reminderOn = ((profiles.first['reminder_on'] as int?) ?? 1) == 1;
    }
    items = await repo.list();
    notifyListeners();
  }

  Future<void> _refreshLocal() async {
    final db = await AppDb.get();
    final child = currentChildForSchedule(
      await db.query('children', orderBy: 'updated_at DESC', limit: 1),
    );
    if (child != null) {
      // Jangan buat baris baru dari jalur sinkron; ensureSetup yang membuat agar tidak ganda.
      final rows = await db.query(
        'immunization_schedule',
        columns: ['id'],
        where: 'childId = ?',
        whereArgs: [child.id],
        limit: 1,
      );
      if (rows.isNotEmpty) await repo.setupForChild(child.id, child.birth);
    }
    await load();
    _rescheduleNotifications();
  }

  /// Dipanggil setelah login / profil bayi tersimpan.
  Future<void> ensureSetup(String childId, DateTime birth) async {
    await repo.setupForChild(childId, birth);
    await load();
    if (reminderOn) {
      try {
        await AppNotifications.requestPermission();
      } catch (_) {}
    }
    _rescheduleNotifications();
    unawaited(SyncService.instance.sync());
  }

  Future<void> setupForChild(String childId, DateTime birth) async {
    await repo.setupForChild(childId, birth);
    await load();
    await SyncService.instance.sync();
  }

  void _rescheduleNotifications() {
    if (!reminderOn) {
      unawaited(AppNotifications.cancelAll().catchError((_) {}));
      return;
    }
    unawaited(AppNotifications.scheduleAll(items).catchError((_) {}));
  }

  Immunization? byId(String id) {
    for (final i in items) {
      if (i.id == id) return i;
    }
    return null;
  }

  /// Imunisasi terdekat yang belum selesai.
  Immunization? get next {
    for (final i in items) {
      if (!i.isDone) return i;
    }
    return null;
  }

  Immunization? nextAfter(String id) {
    for (final i in items) {
      if (!i.isDone && i.id != id) return i;
    }
    return null;
  }

  Future<void> setReminder(bool v) async {
    reminderOn = v;
    notifyListeners();
    await repo.setReminder(v);
    if (v) {
      try {
        await AppNotifications.requestPermission();
      } catch (_) {}
      _rescheduleNotifications();
    } else {
      try {
        await AppNotifications.cancelAll();
      } catch (_) {}
    }
    unawaited(SyncService.instance.sync());
  }

  /// Simpan status selesai di perangkat lalu kirim ke cloud.
  Future<SubmitResult> mark(String id, DateTime date, String place) async {
    await repo.markDone(id, date, place);
    await load();
    _rescheduleNotifications();
    final ok = await SyncService.instance.sync();
    await load();
    if (ok) return const SubmitResult(SubmitStatus.success);
    final err = SyncService.instance.lastError ?? '';
    if (err.contains('koneksi')) return const SubmitResult(SubmitStatus.queued);
    return const SubmitResult(SubmitStatus.error);
  }

  /// Coba kirim ulang data yang belum tersinkron.
  Future<SubmitResult> resend(String id) async {
    final ok = await SyncService.instance.sync();
    await load();
    if (ok) return const SubmitResult(SubmitStatus.success);
    final err = SyncService.instance.lastError ?? '';
    if (err.contains('koneksi')) return const SubmitResult(SubmitStatus.queued);
    return const SubmitResult(SubmitStatus.error);
  }
}

/// Bayi milik pengguna saat ini dari tabel lokal; null bila belum ada.
/// Jadwal tidak boleh dihitung dari identitas bayi akun sebelumnya.
({String id, DateTime birth})? currentChildForSchedule(List<Map<String, Object?>> children) {
  if (children.isEmpty) return null;
  final row = children.first;
  final id = row['id'] as String?;
  final birth = DateTime.tryParse((row['birth_date'] as String?) ?? '');
  if (id == null || id.isEmpty || birth == null) return null;
  return (id: id, birth: birth);
}
