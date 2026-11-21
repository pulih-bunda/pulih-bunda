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
  bool get isPending => status == 'menunggu';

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
