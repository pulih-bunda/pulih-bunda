import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../core/db.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../sync/sync_service.dart';

/// Konten master (artikel, stimulasi, checklist) dari cache lokal + progres user.
class ContentProvider extends ChangeNotifier {
  ContentProvider() {
    SyncService.instance.addListener(_onSync);
  }

  List<Article> articles = [];
  List<StimulationItem> stimulationItems = [];
  List<ChecklistItem> checklistItems = [];
  final Set<String> _stimDone = {};
  final Set<String> _checklistDone = {};

  String? _childId;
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
      _childId = null;
      _stimDone.clear();
      _checklistDone.clear();
      return;
    }
    final last = sync.lastSyncedAt;
    if (last == null || last == _lastSeenSync) return;
    _lastSeenSync = last;
    final childId = _childId;
    if (childId != null) unawaited(load(childId));
  }

  Future<void> load(String? childId) async {
    _childId = childId;
    final db = await AppDb.get();
    final art = await db.query('articles', orderBy: 'sort_order ASC, rowid ASC');
    articles = art.map((e) => Article.fromMap(Map<String, Object?>.from(e))).toList();
    final stim = await db.query('stimulation_items', orderBy: 'sort_order ASC, rowid ASC');
    stimulationItems = stim.map((e) => StimulationItem.fromMap(Map<String, Object?>.from(e))).toList();
    final chk = await db.query('checklist_items', orderBy: 'section ASC, sort_order ASC, rowid ASC');
    checklistItems = chk.map((e) => ChecklistItem.fromMap(Map<String, Object?>.from(e))).toList();

    _stimDone.clear();
    if (childId != null) {
      final rows = await db.query('stimulation_progress', where: 'child_id = ? AND done = 1', whereArgs: [childId]);
      for (final r in rows) {
        _stimDone.add(r['item_id'] as String);
      }
    }
    _checklistDone.clear();
    final crows = await db.query('partner_checklist_progress', where: 'done = 1');
    for (final r in crows) {
      _checklistDone.add(r['item_id'] as String);
    }
    notifyListeners();
  }

  List<String> get stimulationAgeGroups {
    final seen = <String>[];
    for (final i in stimulationItems) {
      if (!seen.contains(i.ageGroup)) seen.add(i.ageGroup);
    }
    return seen;
  }

  List<StimulationItem> stimulationForAge(String group) =>
      stimulationItems.where((i) => i.ageGroup == group).toList();

  List<ChecklistItem> checklistForSection(String section) =>
      checklistItems.where((i) => i.section == section).toList();

  bool isStimDone(String itemId) => _stimDone.contains(itemId);
  bool isChecklistDone(String itemId) => _checklistDone.contains(itemId);

  Future<void> toggleStimulation(StimulationItem item) async {
    final childId = _childId;
    if (childId == null) return;
    final db = await AppDb.get();
    final done = !_stimDone.contains(item.id);
    final existing = await db.query(
      'stimulation_progress',
      where: 'child_id = ? AND item_id = ?',
      whereArgs: [childId, item.id],
      limit: 1,
    );
    final now = isoNow();
    if (existing.isEmpty) {
      await db.insert('stimulation_progress', {
        'id': const Uuid().v4(),
        'child_id': childId,
        'item_id': item.id,
        'age_group': item.ageGroup,
        'done': done ? 1 : 0,
        'updated_at': now,
        'tersinkron': 0,
      });
    } else {
      await db.update(
        'stimulation_progress',
        {'done': done ? 1 : 0, 'updated_at': now, 'tersinkron': 0},
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
    }
    if (done) {
      _stimDone.add(item.id);
    } else {
      _stimDone.remove(item.id);
    }
    notifyListeners();
    unawaited(_syncAndReload());
  }

  Future<void> toggleChecklist(ChecklistItem item) async {
    final db = await AppDb.get();
    final done = !_checklistDone.contains(item.id);
    final existing = await db.query(
      'partner_checklist_progress',
      where: 'item_id = ?',
      whereArgs: [item.id],
      limit: 1,
    );
    final now = isoNow();
    if (existing.isEmpty) {
      await db.insert('partner_checklist_progress', {
        'id': const Uuid().v4(),
        'item_id': item.id,
        'done': done ? 1 : 0,
        'updated_at': now,
        'tersinkron': 0,
      });
    } else {
      await db.update(
        'partner_checklist_progress',
        {'done': done ? 1 : 0, 'updated_at': now, 'tersinkron': 0},
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
    }
    if (done) {
      _checklistDone.add(item.id);
    } else {
      _checklistDone.remove(item.id);
    }
    notifyListeners();
    unawaited(_syncAndReload());
  }

  Future<void> logMilestone(String ageGroup, String summary) async {
    final childId = _childId;
    if (childId == null || summary.trim().isEmpty) return;
    final db = await AppDb.get();
    final now = isoNow();
    await db.insert('milestone_logs', {
      'id': const Uuid().v4(),
      'child_id': childId,
      'age_group': ageGroup,
      'summary': summary.trim(),
      'created_at': now,
      'updated_at': now,
      'tersinkron': 0,
    });
    await _syncAndReload();
  }

  Future<void> _syncAndReload() async {
    await SyncService.instance.sync();
    await load(_childId);
  }
}
