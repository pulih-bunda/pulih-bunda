import 'package:flutter_test/flutter_test.dart';
import 'package:pulih_bunda/core/format.dart';
import 'package:pulih_bunda/core/models.dart';
import 'package:pulih_bunda/features/auth/auth_provider.dart';
import 'package:pulih_bunda/features/mood/mood_provider.dart';

void main() {
  test('fmtDate memakai nama bulan Indonesia', () {
    expect(fmtDate(DateTime(2026, 11, 10)), '10 November 2026');
  });

  test('addMonths menjaga akhir bulan', () {
    expect(addMonths(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
    expect(addMonths(DateTime(2026, 11, 15), 2), DateTime(2027, 1, 15));
    expect(addMonths(DateTime(2026, 11, 30), 3), DateTime(2027, 2, 28));
  });

  test('isoDate berformat yyyy-MM-dd', () {
    expect(isoDate(DateTime(2026, 3, 5)), '2026-03-05');
  });

  test('normIso menormalkan ke UTC', () {
    expect(normIso('2026-04-01T10:00:00+07:00'), '2026-04-01T03:00:00.000Z');
    expect(normIso(null), '');
  });

  test('usia bayi dalam bulan penuh', () {
    expect(ageInMonths(DateTime(2026, 1, 31), DateTime(2026, 2, 27)), 0);
    expect(ageInMonths(DateTime(2026, 1, 31), DateTime(2026, 3, 1)), 1);
    expect(ageInMonths(DateTime(2026, 1, 10), DateTime(2026, 6, 10)), 5);
  });

  test('kelompok usia stimulasi mengikuti bulan', () {
    expect(ageGroupForMonths(0), '0-1 bulan');
    expect(ageGroupForMonths(1), '0-1 bulan');
    expect(ageGroupForMonths(2), '2-3 bulan');
    expect(ageGroupForMonths(3), '2-3 bulan');
    expect(ageGroupForMonths(4), '4-6 bulan');
    expect(ageGroupForMonths(10), '4-6 bulan');
  });

  test('buat jadwal dari master: tanggal benar, urutan urut, semua belum selesai', () {
    final master = <Map<String, Object?>>[
      {'id': 'b', 'nama_imunisasi': 'MR 1', 'usia_rekomendasi': 9, 'urutan': 2, 'sumber_rujukan': 'draf'},
      {'id': 'a', 'nama_imunisasi': 'HB-0', 'usia_rekomendasi': 0, 'urutan': 1, 'sumber_rujukan': 'draf'},
      {'id': 'c', 'nama_imunisasi': 'DPT 1', 'usia_rekomendasi': 2, 'urutan': 3, 'sumber_rujukan': 'draf'},
    ];
    final rows = buildImmunizationRows(
      childId: 'child-1',
      birth: DateTime(2026, 1, 31),
      master: master,
      nowIso: '2026-04-01T00:00:00.000Z',
      newId: () => 'id-${master.length}',
    );
    expect(rows.length, 3);
    expect(rows.map((r) => r['namaImunisasi']).toList(), ['HB-0', 'MR 1', 'DPT 1']);
    expect(rows.every((r) => r['status'] == 'belum'), isTrue);
    expect(rows.every((r) => r['tersinkron'] == 0), isTrue);
    expect(rows.every((r) => r['tanggalDiberikan'] == null), isTrue);
    expect(rows[0]['tanggalJadwal'], '2026-01-31');
    expect(rows[1]['tanggalJadwal'], '2026-10-31');
    expect(rows[2]['tanggalJadwal'], '2026-03-31');
    expect(rows[0]['childId'], 'child-1');
    expect(rows[0]['id'], isNotEmpty);
  });

  test('tidak ada jadwal selesai otomatis walau tanggal lahir lampau', () {
    final rows = buildImmunizationRows(
      childId: 'c',
      birth: DateTime(2024, 1, 1),
      master: [
        {'id': 'x', 'nama_imunisasi': 'HB-0', 'usia_rekomendasi': 0, 'urutan': 1, 'sumber_rujukan': ''},
      ],
      nowIso: '2026-04-01T00:00:00.000Z',
    );
    expect(rows.single['status'], 'belum');
    expect(rows.single['tanggalDiberikan'], isNull);
  });

  test('friendlyAuthError menerjemahkan galat umum', () {
    expect(friendlyAuthError(Exception('Invalid login credentials')), 'Email atau kata sandi salah');
    expect(friendlyAuthError(Exception('SocketException: Failed host lookup')), 'Tidak ada koneksi internet');
    expect(friendlyAuthError(Exception('Email not confirmed')), contains('belum dikonfirmasi'));
    expect(friendlyAuthError(Exception('User already registered')), contains('sudah terdaftar'));
  });

  test('roleMismatchError menolak peran yang tidak sesuai akun', () {
    expect(roleMismatchError(storedRole: null, chosenRole: UserRole.suami), isNull);
    expect(roleMismatchError(storedRole: 'ibu', chosenRole: UserRole.ibu), isNull);
    expect(
      roleMismatchError(storedRole: 'ibu', chosenRole: UserRole.suami),
      'Akun ini terdaftar sebagai Ibu. Silakan masuk melalui pilihan Ibu.',
    );
    expect(
      roleMismatchError(storedRole: 'suami', chosenRole: UserRole.ibu),
      contains('terdaftar sebagai Suami'),
    );
  });

  test('label mood tampil sesuai nilai', () {
    expect(moodLabel('senang'), 'Senang');
    expect(moodLabel('baik'), 'Tenang');
    expect(moodLabel('biasa'), 'Biasa');
    expect(moodLabel('cemas'), 'Cemas');
    expect(moodLabel('sedih'), 'Sedih');
  });

  test('Article.fromMap menangani JSON rusak tanpa crash', () {
    final a = Article.fromMap({
      'id': 'a',
      'category': 'baby_blues',
      'title': 'Judul',
      'subtitle': 'Sub',
      'icon': 'favorite',
      'alert_text': 'Alert',
      'sections': 'bukan-json',
      'sort_order': 1,
    });
    expect(a.title, 'Judul');
    expect(a.sections, isEmpty);
  });
}
