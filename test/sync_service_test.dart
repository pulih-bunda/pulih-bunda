import 'package:flutter_test/flutter_test.dart';
import 'package:pulih_bunda/features/sync/sync_service.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

class _FakeDb implements Database {
  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async =>
      [
        {'id': 'c1', 'name': 'Aisyah', 'tersinkron': 0},
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('dirtyRows mengembalikan List<Map<String, dynamic>>', () async {
    final rows = await SyncService.instance.dirtyRows(_FakeDb(), 'children');
    final Future<List<Map<String, dynamic>>> typed = Future.value(rows);
    expect(await typed, [
      {'id': 'c1', 'name': 'Aisyah', 'tersinkron': 0},
    ]);
  });
}
