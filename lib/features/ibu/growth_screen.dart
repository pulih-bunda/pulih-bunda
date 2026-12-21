import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/content_icons.dart';
import '../../core/models.dart';
import '../../shared/theme/pb_theme.dart';
import '../../shared/widgets/pb_widgets.dart';
import '../auth/auth_provider.dart';
import '../content/content_provider.dart';

class GrowthScreen extends StatefulWidget {
  const GrowthScreen({super.key});
  @override
  State<GrowthScreen> createState() => _GrowthScreenState();
}

class _GrowthScreenState extends State<GrowthScreen> {
  String? _age;
  bool _logging = false;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final content = context.watch<ContentProvider>();
    final groups = content.stimulationAgeGroups;
    if (groups.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: const [
          PbPageHeader(title: 'Tumbuh Kembang', showBack: false),
          PbCard(
            child: Text(
              'Konten stimulasi belum termuat. Pastikan perangkat terhubung internet lalu buka kembali halaman ini.',
              style: PbText.bodySecondary,
            ),
          ),
        ],
      );
    }
    final babyGroup = ageGroupForMonths(ageInMonths(auth.babyBirth, DateTime.now()));
    final selected = (_age != null && groups.contains(_age)) ? _age! : (groups.contains(babyGroup) ? babyGroup : groups.first);
    final items = content.stimulationForAge(selected);
    final done = items.where((i) => content.isStimDone(i.id)).toList();
    final doneTitles = done.map((e) => e.title).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        const PbPageHeader(title: 'Tumbuh Kembang', showBack: false),
        PbCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selected,
                    isExpanded: true,
                    style: PbText.value,
                    items: [for (final k in groups) DropdownMenuItem(value: k, child: Text(k))],
                    onChanged: (v) => setState(() => _age = v ?? selected),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Text('Progres hari ini', style: PbText.caption),
            const Spacer(),
            Text('${done.length}/${items.length}', style: PbText.caption),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: items.isEmpty ? 0 : done.length / items.length,
            minHeight: 10,
            color: PbColors.rose,
            backgroundColor: PbColors.roseTint,
          ),
        ),
        const SizedBox(height: 20),
        const Text('Stimulasi untuk dicoba', style: PbText.h2),
        const SizedBox(height: 12),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PbChecklistItem(
              label: item.title,
              icon: iconForKey(item.icon),
              checked: content.isStimDone(item.id),
              onTap: () => content.toggleStimulation(item),
            ),
          ),
        const SizedBox(height: 12),
        PbPrimaryButton(
          label: 'Catat milestone',
          loading: _logging,
          onPressed: done.isEmpty || _logging
              ? null
              : () async {
                  final messenger = ScaffoldMessenger.of(context);
                  setState(() => _logging = true);
                  await content.logMilestone(selected, '$selected: ${doneTitles.join(', ')}');
                  if (!mounted) return;
                  setState(() => _logging = false);
                  messenger.showSnackBar(const SnackBar(content: Text('Milestone dicatat dan disinkronkan')));
                },
        ),
      ],
    );
  }
}
