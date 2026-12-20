const _months = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

String fmtDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

String isoDate(DateTime d) {
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year}-$m-$day';
}

DateTime parseIso(String s) => DateTime.parse(s);

DateTime addMonths(DateTime d, int months) {
  final y = d.year + ((d.month - 1 + months) ~/ 12);
  final mo = (d.month - 1 + months) % 12 + 1;
  final last = DateTime(y, mo + 1, 0).day;
  return DateTime(y, mo, d.day > last ? last : d.day);
}

String ageLabel(int months) => months == 0 ? '0-24 jam' : '$months bulan';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Waktu perubahan untuk sinkronisasi (UTC ISO-8601).
String isoNow() => DateTime.now().toUtc().toIso8601String();

/// Normalisasi timestamp dari cloud/local menjadi UTC ISO-8601 agar bisa dibandingkan.
String normIso(String? value) {
  if (value == null || value.isEmpty) return '';
  final parsed = DateTime.tryParse(value);
  return parsed == null ? value : parsed.toUtc().toIso8601String();
}
