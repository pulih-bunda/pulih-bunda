import 'package:flutter_test/flutter_test.dart';
import 'package:pulih_bunda/features/immunization/immunization_provider.dart';

void main() {
  test('jadwal tidak memakai bayi lama saat tabel anak kosong', () {
    expect(currentChildForSchedule([]), isNull);
    expect(currentChildForSchedule([
      {'id': '', 'birth_date': '2026-09-23'},
      {'id': 'c1', 'birth_date': 'bukan-tanggal'},
    ]), isNull);
  });

  test('jadwal memakai bayi saat ini dari tabel lokal', () {
    final child = currentChildForSchedule([
      {'id': 'c148440e', 'birth_date': '2026-12-20'},
      {'id': 'lama', 'birth_date': '2026-09-23'},
    ]);
    expect(child?.id, 'c148440e');
    expect(child?.birth, DateTime(2026, 12, 20));
  });
}
