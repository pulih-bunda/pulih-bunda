import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../shared/theme/pb_theme.dart';
import '../../shared/widgets/pb_widgets.dart';
import '../auth/auth_provider.dart';
import '../content/content_provider.dart';
import '../immunization/immunization_provider.dart';
import '../immunization/immunization_screens.dart';
import '../mood/mood_provider.dart';
import '../profile/profile_screen.dart';
import 'education_screen.dart';
import 'growth_screen.dart';
import 'journal_screen.dart';

class IbuShell extends StatefulWidget {
  const IbuShell({super.key});
  @override
  State<IbuShell> createState() => _IbuShellState();
}

class _IbuShellState extends State<IbuShell> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    context.read<ImmunizationProvider>().ensureSetup(auth.childId!, auth.babyBirth);
    context.read<MoodProvider>().load();
    context.read<ContentProvider>().load(auth.childId);
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _IbuHome(onOpenTab: (i) => setState(() => _tab = i)),
      const EducationScreen(),
      const JournalScreen(),
      const GrowthScreen(),
    ];
    return Scaffold(
      body: SafeArea(bottom: false, child: IndexedStack(index: _tab, children: pages)),
      bottomNavigationBar: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PbDisclaimer(),
            PbBottomNav(
              index: _tab,
              onTap: (i) => setState(() => _tab = i),
              items: const [
                PbNavItem(Icons.home_outlined, 'Beranda'),
                PbNavItem(Icons.menu_book_outlined, 'Edukasi'),
                PbNavItem(Icons.edit_note_outlined, 'Jurnal'),
                PbNavItem(Icons.spa_outlined, 'Tumbuh Kembang'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class MoodSelector extends StatelessWidget {
  const MoodSelector({super.key, required this.selected, required this.onSelect});
  final String? selected;
  final ValueChanged<String> onSelect;

  static const _icons = <String, IconData>{
    'senang': Icons.sentiment_very_satisfied_outlined,
    'baik': Icons.sentiment_satisfied_outlined,
    'biasa': Icons.sentiment_neutral_outlined,
    'cemas': Icons.sentiment_dissatisfied_outlined,
    'sedih': Icons.sentiment_very_dissatisfied_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final m in moodOptions)
          Expanded(
            child: Semantics(
              button: true,
              selected: selected == m.$2,
              label: 'Perasaan ${m.$1}',
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => onSelect(m.$2),
                child: Container(
                  height: 82,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: selected == m.$2 ? PbColors.roseTint : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: selected == m.$2 ? PbColors.rose : PbColors.border),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(_icons[m.$2], size: 30, color: selected == m.$2 ? PbColors.rose : PbColors.ink),
                      const SizedBox(height: 8),
                      Text(m.$1, style: PbText.caption.copyWith(color: PbColors.ink, fontSize: 11)),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _IbuHome extends StatelessWidget {
  const _IbuHome({required this.onOpenTab});
  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final ip = context.watch<ImmunizationProvider>();
    final content = context.watch<ContentProvider>();
    final mood = context.read<MoodProvider>();
    final days = DateTime.now().difference(auth.babyBirth).inDays;
    final next = ip.next;
    final group = ageGroupForMonths(ageInMonths(auth.babyBirth, DateTime.now()));
    final groupItems = content.stimulationForAge(group);
    final suggestions = groupItems.isNotEmpty ? groupItems : content.stimulationItems;
    final todayStim = suggestions.isEmpty ? null : suggestions.first;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hari ke-$days bersama ${auth.babyName.toLowerCase() == 'si kecil' ? 'si kecil' : auth.babyName}', style: PbText.caption),
                  const SizedBox(height: 4),
                  const Text('Halo, Bunda', style: PbText.title),
                ],
              ),
            ),
            PbAvatar(
              initial: auth.initial,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileScreen())),
            ),
          ],
        ),
        const SizedBox(height: 20),
        PbCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Bagaimana perasaan Bunda hari ini?', style: PbText.bodyBold),
              const SizedBox(height: 16),
              MoodSelector(
                selected: null,
                onSelect: (level) {
                  mood.select(level);
                  onOpenTab(2);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Material(
          color: PbColors.rose,
          borderRadius: BorderRadius.circular(24),
          elevation: 0,
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: next == null
                ? null
                : () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ImmunizationListScreen(), settings: const RouteSettings(name: kRouteS02)),
                    ),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: PbColors.rose.withOpacity(0.16), offset: const Offset(0, 6), blurRadius: 16)],
              ),
              child: Row(
                children: [
                  Container(
                    width: 64,
                    height: 68,
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), borderRadius: BorderRadius.circular(16)),
                    child: next == null
                        ? const Icon(Icons.check, color: Colors.white)
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(parseIso(next.dueDate).day.toString(),
                                  style: PbText.heroTitle.copyWith(fontSize: 26)),
                              Text(_monthShort(parseIso(next.dueDate).month),
                                  style: PbText.caption.copyWith(color: Colors.white)),
                            ],
                          ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.vaccines_outlined, size: 13, color: Colors.white),
                            const SizedBox(width: 5),
                            Text('Imunisasi berikutnya', style: PbText.caption.copyWith(color: Colors.white)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(next?.name ?? 'Belum ada jadwal',
                            style: PbText.heroTitle.copyWith(fontSize: 22), maxLines: 2, overflow: TextOverflow.ellipsis),
                        if (next != null)
                          Text(fmtDate(parseIso(next.dueDate)), style: PbText.caption.copyWith(color: Colors.white)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: Colors.white),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        PbCard(
          color: PbColors.roseTint,
          onTap: () => onOpenTab(3),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.auto_awesome_outlined, size: 14, color: PbColors.rose),
                      const SizedBox(width: 5),
                      Text('Stimulasi hari ini', style: PbText.caption.copyWith(color: PbColors.roseDeep)),
                    ]),
                    const SizedBox(height: 8),
                    Text(todayStim?.title ?? 'Konten stimulasi belum termuat',
                        style: const TextStyle(fontFamily: 'Newsreader', fontSize: 22, height: 1.2, color: PbColors.ink)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.chevron_right, color: PbColors.rose),
            ],
          ),
        ),
      ],
    );
  }

  static String _monthShort(int m) =>
      const ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'][m - 1];
}
