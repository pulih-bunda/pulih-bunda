import 'dart:convert';

import 'package:uuid/uuid.dart';

import 'format.dart';

class Immunization {
  Immunization({
    required this.id,
    required this.childId,
    required this.name,
    required this.ageMonths,
    required this.dueDate,
    required this.status,
    this.givenDate,
    this.place,
    required this.synced,
    required this.source,
  });

  final String id;
  final String childId;
  final String name;
  final int ageMonths;
  final String dueDate;
  final String status; // belum | menunggu | sudah
  final String? givenDate;
  final String? place;
  final bool synced;
  final String source;

  bool get isDone => status == 'sudah';
  bool get isPending => status == 'menunggu' || (isDone && !synced);

  factory Immunization.fromMap(Map<String, Object?> m) => Immunization(
        id: m['id'] as String,
        childId: m['childId'] as String,
        name: m['namaImunisasi'] as String,
        ageMonths: m['usiaRekomendasi'] as int,
        dueDate: m['tanggalJadwal'] as String,
        status: m['status'] as String,
        givenDate: m['tanggalDiberikan'] as String?,
        place: m['tempat'] as String?,
        synced: (m['tersinkron'] as int) == 1,
        source: m['sumberRujukan'] as String,
      );
}

class ArticleSection {
  const ArticleSection(this.heading, this.points);
  final String heading;
  final List<String> points;
}

class Article {
  const Article({
    required this.id,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.alertText,
    required this.sections,
    required this.sortOrder,
  });

  final String id;
  final String category;
  final String title;
  final String subtitle;
  final String icon;
  final String alertText;
  final List<ArticleSection> sections;
  final int sortOrder;

  factory Article.fromMap(Map<String, Object?> m) {
    final sections = <ArticleSection>[];
    try {
      final decoded = jsonDecode((m['sections'] as String?) ?? '[]');
      if (decoded is List) {
        for (final s in decoded) {
          if (s is Map) {
            final points = (s['points'] is List)
                ? (s['points'] as List).map((e) => e.toString()).toList()
                : const <String>[];
            sections.add(ArticleSection(s['heading']?.toString() ?? '', points));
          }
        }
      }
    } catch (_) {
      // Konten rusak dilewati agar layar tetap bisa dibuka.
    }
    return Article(
      id: m['id'] as String,
      category: (m['category'] as String?) ?? '',
      title: (m['title'] as String?) ?? '',
      subtitle: (m['subtitle'] as String?) ?? '',
      icon: (m['icon'] as String?) ?? '',
      alertText: (m['alert_text'] as String?) ?? '',
      sections: sections,
      sortOrder: (m['sort_order'] as int?) ?? 0,
    );
  }
}

class StimulationItem {
  const StimulationItem({
    required this.id,
    required this.ageGroup,
    required this.title,
    required this.icon,
    required this.sortOrder,
  });

  final String id;
  final String ageGroup;
  final String title;
  final String icon;
  final int sortOrder;

  factory StimulationItem.fromMap(Map<String, Object?> m) => StimulationItem(
        id: m['id'] as String,
        ageGroup: (m['age_group'] as String?) ?? '',
        title: (m['title'] as String?) ?? '',
        icon: (m['icon'] as String?) ?? '',
        sortOrder: (m['sort_order'] as int?) ?? 0,
      );
}

class ChecklistItem {
  const ChecklistItem({
    required this.id,
    required this.section,
    required this.title,
    required this.sortOrder,
  });

  final String id;
  final String section;
  final String title;
  final int sortOrder;

  factory ChecklistItem.fromMap(Map<String, Object?> m) => ChecklistItem(
        id: m['id'] as String,
        section: (m['section'] as String?) ?? '',
        title: (m['title'] as String?) ?? '',
        sortOrder: (m['sort_order'] as int?) ?? 0,
      );
}

/// Usia bayi dalam bulan penuh pada tanggal [on].
int ageInMonths(DateTime birth, DateTime on) {
  final b = dateOnly(birth);
  final d = dateOnly(on);
  var months = (d.year - b.year) * 12 + d.month - b.month;
  if (d.day < b.day) months -= 1;
  return months < 0 ? 0 : months;
}

/// Kelompok usia untuk konten stimulasi berdasarkan usia bulan.
String ageGroupForMonths(int months) {
  if (months <= 1) return '0-1 bulan';
  if (months <= 3) return '2-3 bulan';
  return '4-6 bulan';
}

/// Bangun baris jadwal lokal dari master imunisasi. Semua jadwal baru berstatus
/// 'belum' (tidak ada yang otomatis selesai). Dipisah murni agar bisa diuji.
List<Map<String, Object?>> buildImmunizationRows({
  required String childId,
  required DateTime birth,
  required List<Map<String, Object?>> master,
  required String nowIso,
  String Function()? newId,
}) {
  final rows = <Map<String, Object?>>[];
  final sorted = [...master]..sort(
      (a, b) => ((a['urutan'] as int?) ?? 0).compareTo((b['urutan'] as int?) ?? 0),
    );
  for (final m in sorted) {
    final months = (m['usia_rekomendasi'] as int?) ?? 0;
    final due = addMonths(dateOnly(birth), months);
    rows.add({
      'id': newId?.call() ?? const Uuid().v4(),
      'childId': childId,
      'namaImunisasi': (m['nama_imunisasi'] as String?) ?? '',
      'usiaRekomendasi': months,
      'tanggalJadwal': isoDate(due),
      'status': 'belum',
      'tanggalDiberikan': null,
      'tempat': null,
      'tersinkron': 0,
      'sumberRujukan': (m['sumber_rujukan'] as String?) ?? '',
      'updated_at': nowIso,
    });
  }
  return rows;
}
