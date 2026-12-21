import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/content_icons.dart';
import '../../core/models.dart';
import '../../shared/theme/pb_theme.dart';
import '../../shared/widgets/pb_widgets.dart';
import '../content/content_provider.dart';

const _categoryLabels = <String, String>{
  'baby_blues': 'Baby Blues',
  'menyusui': 'Menyusui',
  'mpasi': 'MPASI',
  'pemulihan': 'Pemulihan',
};

String _categoryLabel(String id) {
  if (_categoryLabels.containsKey(id)) return _categoryLabels[id]!;
  if (id.isEmpty) return id;
  return id[0].toUpperCase() + id.substring(1).replaceAll('_', ' ');
}

class EducationScreen extends StatefulWidget {
  const EducationScreen({super.key});
  @override
  State<EducationScreen> createState() => _EducationScreenState();
}

class _EducationScreenState extends State<EducationScreen> {
  String? _cat;

  @override
  Widget build(BuildContext context) {
    final content = context.watch<ContentProvider>();
    final articles = content.articles;
    final categories = <String>[];
    for (final a in articles) {
      if (!categories.contains(a.category)) categories.add(a.category);
    }
    final selected = (_cat != null && categories.contains(_cat)) ? _cat! : (categories.isEmpty ? '' : categories.first);
    final list = articles.where((a) => a.category == selected).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        const PbPageHeader(title: 'Edukasi', showBack: false),
        const Text('Informasi tepercaya untuk Bunda', style: PbText.bodySecondary),
        const SizedBox(height: 16),
        if (articles.isEmpty)
          const PbCard(
            child: Text(
              'Konten edukasi belum termuat. Pastikan perangkat terhubung internet lalu buka kembali halaman ini.',
              style: PbText.bodySecondary,
            ),
          )
        else ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final c in categories)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Semantics(
                      button: true,
                      selected: selected == c,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => setState(() => _cat = c),
                        child: Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: selected == c ? PbColors.rose : Colors.white,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: selected == c ? PbColors.rose : PbColors.border),
                          ),
                          child: Text(
                            _categoryLabel(c),
                            style: PbText.bodyBold.copyWith(color: selected == c ? Colors.white : PbColors.ink),
                          ),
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
                    child: Icon(iconForKey(a.icon), color: PbColors.rose),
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
      ],
    );
  }
}

class ArticleDetailScreen extends StatelessWidget {
  const ArticleDetailScreen({super.key, required this.article});
  final Article article;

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
                      child: Icon(iconForKey(article.icon), size: 52, color: PbColors.rose),
                    ),
                    const SizedBox(height: 16),
                    Text(article.title, style: PbText.title.copyWith(fontSize: 30)),
                    const SizedBox(height: 16),
                    for (final s in article.sections) ...[
                      Text(s.heading, style: PbText.h2),
                      const SizedBox(height: 8),
                      for (final point in s.points)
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
                    const Text(
                      'Sumber rujukan: Kemenkes / IDAI / WHO (draf konten, perlu ditinjau tim)',
                      style: PbText.caption,
                    ),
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
