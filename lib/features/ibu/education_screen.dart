import 'package:flutter/material.dart';
import '../../shared/theme/pb_theme.dart';
import '../../shared/widgets/pb_widgets.dart';

/// CONTOH KONTEN (draf). Wajib ditinjau dua anggota tim terhadap Kemenkes/IDAI/WHO sebelum rilis.
/// TODO(content): pindahkan ke assets/content/articles.json (ArticleService).
class _Article {
  const _Article(this.category, this.title, this.subtitle, this.icon, this.sections, this.alertText);
  final String category;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<(String, List<String>)> sections;
  final String alertText;
}

const _topics = <(String, String)>[
  ('baby_blues', 'Baby Blues'),
  ('menyusui', 'Menyusui'),
  ('mpasi', 'MPASI'),
  ('pemulihan', 'Pemulihan'),
];

const _articles = <_Article>[
  _Article(
    'baby_blues',
    'Mengenal baby blues',
    'Perubahan emosi setelah melahirkan',
    Icons.favorite_border,
    [
      ('Apa itu', ['Perubahan hormon setelah melahirkan dapat membuat emosi naik turun.', 'Merasa mudah menangis atau cemas cukup sering dialami ibu baru.']),
      ('Yang bisa membantu', ['Istirahat saat bayi tidur dan minta bantuan pasangan atau keluarga.', 'Ceritakan perasaan Bunda kepada orang yang dipercaya.']),
    ],
    'Jika rasa sedih berlangsung lebih dari dua minggu, atau muncul pikiran menyakiti diri atau bayi, segera hubungi bidan/dokter.',
  ),
  _Article(
    'menyusui',
    'Dasar-dasar menyusui',
    'Posisi dan tanda bayi kenyang',
    Icons.water_drop_outlined,
    [
      ('Mulai dengan nyaman', ['Cari posisi duduk yang nyaman dan topang punggung.', 'Susui bayi saat muncul tanda lapar, tidak harus menunggu menangis.']),
      ('Perhatikan', ['Pastikan mulut bayi menempel dengan baik pada payudara.', 'Minum air putih yang cukup selama menyusui.']),
    ],
    'Jika payudara nyeri hebat, bengkak disertai demam, atau bayi sulit menyusu, hubungi bidan/dokter.',
  ),
  _Article(
    'mpasi',
    'Mengenal MPASI',
    'Persiapan makanan pendamping ASI',
    Icons.restaurant_outlined,
    [
      ('Kapan mulai', ['MPASI umumnya mulai sekitar usia 6 bulan.', 'Pastikan bayi menunjukkan tanda siap, misalnya dapat duduk dengan topangan.']),
      ('Tips', ['Kenalkan satu jenis makanan baru dalam satu waktu.', 'Jaga kebersihan alat makan bayi.']),
    ],
    'Jika bayi muncul ruam, sesak, atau bengkak setelah makan, hentikan dan segera hubungi bidan/dokter.',
  ),
  _Article(
    'pemulihan',
    'Pemulihan pasca melahirkan',
    'Istirahat dan kontrol rutin',
    Icons.monitor_heart_outlined,
    [
      ('Istirahat', ['Beri waktu tubuh untuk pulih dan hindari aktivitas berat.', 'Makan teratur dan cukup minum.']),
      ('Kontrol', ['Datang ke jadwal kontrol sesuai anjuran bidan/dokter.', 'Catat keluhan agar mudah disampaikan saat kontrol.']),
    ],
    'Segera hubungi bidan/dokter jika demam, perdarahan banyak, atau nyeri yang makin berat.',
  ),
];

class EducationScreen extends StatefulWidget {
  const EducationScreen({super.key});
  @override
  State<EducationScreen> createState() => _EducationScreenState();
}

class _EducationScreenState extends State<EducationScreen> {
  String _cat = 'baby_blues';

  @override
  Widget build(BuildContext context) {
    final list = _articles.where((a) => a.category == _cat).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        const PbPageHeader(title: 'Edukasi', showBack: false),
        const Text('Informasi tepercaya untuk Bunda', style: PbText.bodySecondary),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final t in _topics)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Semantics(
                    button: true,
                    selected: _cat == t.$1,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => setState(() => _cat = t.$1),
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _cat == t.$1 ? PbColors.rose : Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: _cat == t.$1 ? PbColors.rose : PbColors.border),
                        ),
                        child: Text(t.$2,
                            style: PbText.bodyBold.copyWith(color: _cat == t.$1 ? Colors.white : PbColors.ink)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final a in list)
          PbCard(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ArticleDetailScreen(article: a))),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 56,
                  decoration: BoxDecoration(color: PbColors.roseTint, borderRadius: BorderRadius.circular(16)),
                  child: Icon(a.icon, color: PbColors.rose),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.title, style: PbText.h2),
                      const SizedBox(height: 4),
                      Text(a.subtitle, style: PbText.bodySecondary),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: PbColors.secondary),
              ],
            ),
          ),
      ],
    );
  }
}

class ArticleDetailScreen extends StatelessWidget {
  const ArticleDetailScreen({super.key, required this.article});
  final _Article article;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              const PbPageHeader(title: 'Artikel'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 16),
                  children: [
                    Container(
                      height: 96,
                      decoration: BoxDecoration(color: PbColors.roseTint, borderRadius: BorderRadius.circular(24)),
                      child: Icon(article.icon, size: 52, color: PbColors.rose),
                    ),
                    const SizedBox(height: 16),
                    Text(article.title, style: PbText.title.copyWith(fontSize: 30)),
                    const SizedBox(height: 16),
                    for (final s in article.sections) ...[
                      Text(s.$1, style: PbText.h2),
                      const SizedBox(height: 8),
                      for (final point in s.$2)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 8, right: 8),
                                child: Icon(Icons.circle, size: 5, color: PbColors.rose),
                              ),
                              Expanded(child: Text(point, style: PbText.body)),
                            ],
                          ),
                        ),
                      const SizedBox(height: 12),
                    ],
                    PbMedicalAlert(title: 'Kapan harus ke bidan/dokter', text: article.alertText),
                    const SizedBox(height: 12),
                    const Text('Sumber rujukan: Kemenkes / IDAI / WHO (draf konten, perlu ditinjau tim)', style: PbText.caption),
                  ],
                ),
              ),
              const PbDisclaimer(),
            ],
          ),
        ),
      ),
    );
  }
}
