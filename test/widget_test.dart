import 'package:flutter_test/flutter_test.dart';
import 'package:pulih_bunda/core/format.dart';

void main() {
  test('fmtDate memakai nama bulan Indonesia', () {
    expect(fmtDate(DateTime(2026, 11, 10)), '10 November 2026');
  });

  test('addMonths menjaga akhir bulan', () {
    expect(addMonths(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
    expect(addMonths(DateTime(2026, 11, 15), 2), DateTime(2027, 1, 15));
  });

  test('isoDate berformat yyyy-MM-dd', () {
    expect(isoDate(DateTime(2026, 3, 5)), '2026-03-05');
  });
}
