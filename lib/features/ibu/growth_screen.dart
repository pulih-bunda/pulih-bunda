import 'package:flutter/material.dart';
import '../../shared/theme/pb_theme.dart';
import '../../shared/widgets/pb_widgets.dart';

/// CONTOH KONTEN (draf). TODO(content): tinjau terhadap rujukan resmi sebelum rilis.
const _groups = <String, List<(String, IconData)>>{
  '0-1 bulan': [
    ('Tatap wajah bayi sambil berbicara pelan', Icons.visibility_outlined),
    ('Dekap dan sentuh bayi dengan lembut', Icons.child_care),
    ('Perdengarkan suara atau nyanyian lembut', Icons.music_note_outlined),
    ('Tunjukkan benda kontras di depan mata bayi', Icons.back_hand_outlined),
  ],
  '2-3 bulan': [
    ('Ajak bayi tersenyum dan berbalas suara', Icons.visibility_outlined),
    ('Latih tengkurap sebentar saat bayi terjaga dan diawasi', Icons.child_care),
    ('Dengarkan musik atau cerita sederhana', Icons.music_note_outlined),
    ('Beri mainan yang mudah digenggam', Icons.back_hand_outlined),
  ],
  '4-6 bulan': [
    ('Letakkan mainan agar bayi berusaha meraih', Icons.visibility_outlined),
    ('Ajak bermain cilukba', Icons.child_care),
    ('Tirukan suara yang bayi buat', Icons.music_note_outlined),
    ('Biarkan bayi meraba berbagai tekstur aman', Icons.back_hand_outlined),
  ],
};

class GrowthScreen extends StatefulWidget {
  const GrowthScreen({super.key});
  @override
  State<GrowthScreen> createState() => _GrowthScreenState();
}

class _GrowthScreenState extends State<GrowthScreen> {
  String _age = '0-1 bulan';
  final Map<String, Set<int>> _done = {};

  @override
  Widget build(BuildContext context) {
    final items = _groups[_age]!;
    final done = _done.putIfAbsent(_age, () => {});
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
                    value: _age,
                    isExpanded: true,
                    style: PbText.value,
                    items: [for (final k in _groups.keys) DropdownMenuItem(value: k, child: Text(k))],
                    onChanged: (v) => setState(() => _age = v ?? _age),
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
            value: done.length / items.length,
            minHeight: 10,
            color: PbColors.rose,
            backgroundColor: PbColors.roseTint,
          ),
        ),
        const SizedBox(height: 20),
        const Text('Stimulasi untuk dicoba', style: PbText.h2),
        const SizedBox(height: 12),
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PbChecklistItem(
              label: items[i].$1,
              icon: items[i].$2,
              checked: done.contains(i),
              onTap: () => setState(() => done.contains(i) ? done.remove(i) : done.add(i)),
            ),
          ),
        const SizedBox(height: 12),
        PbPrimaryButton(
          label: 'Catat milestone',
          onPressed: done.isEmpty
              ? null
              : () => ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('Milestone dicatat di perangkat'))),
          // TODO(data): simpan ke tabel MilestoneLog (UUID, childId, namaStimulasi, usiaBulan).
        ),
      ],
    );
  }
}
