import 'package:flutter/foundation.dart';
import '../../core/models.dart';
import 'immunization_repository.dart';

class ImmunizationProvider extends ChangeNotifier {
  final ImmunizationRepository repo = ImmunizationRepository();
  List<Immunization> items = [];
  bool reminderOn = true;

  Future<void> load() async {
    items = await repo.list();
    notifyListeners();
  }

  Future<void> ensureSetup(String childId, DateTime birth) async {
    await load();
    if (items.isEmpty) await setupForChild(childId, birth);
  }

  Future<void> setupForChild(String childId, DateTime birth) async {
    await repo.regenerate(childId, birth);
    await load();
  }

  Immunization? byId(String id) {
    for (final i in items) {
      if (i.id == id) return i;
    }
    return null;
  }

  /// Imunisasi terdekat yang belum Sudah.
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

  void setReminder(bool v) {
    reminderOn = v;
    notifyListeners();
    // TODO(notif): pasang/batalkan notifikasi lokal 1 hari sebelum jadwal.
  }

  Future<SubmitResult> mark(String id, DateTime date, String place) async {
    final r = await repo.mark(id, date, place);
    await load();
    return r;
  }

  Future<SubmitResult> resend(String id) async {
    final r = await repo.resend(id);
    await load();
    return r;
  }

  Future<bool> checkStatus(String id) async {
    final ok = await repo.checkStatus(id);
    await load();
    return ok;
  }

  Future<void> acceptServer(String id, String date, String place) async {
    await repo.acceptServer(id, date, place);
    await load();
  }
}
