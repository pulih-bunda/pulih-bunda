import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/format.dart';
import '../../shared/theme/pb_theme.dart';
import '../../shared/widgets/pb_widgets.dart';
import '../mood/mood_provider.dart';
import 'ibu_shell.dart';

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});
  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = context.watch<MoodProvider>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        const PbPageHeader(title: 'Jurnal Mood', showBack: false),
        Text(fmtDate(DateTime.now()), style: PbText.caption),
        const SizedBox(height: 16),
        const Text('Bagaimana perasaan Bunda hari ini?', style: PbText.bodyBold),
        const SizedBox(height: 12),
        MoodSelector(selected: m.selected, onSelect: m.select),
        const SizedBox(height: 20),
        PbTextField(
          label: 'Catatan singkat',
          hint: 'Tulis apa yang Bunda rasakan (opsional)',
          controller: _note,
          maxLines: 3,
          maxLength: 200,
        ),
        const SizedBox(height: 16),
        PbPrimaryButton(
          label: 'Simpan',
          onPressed: m.selected == null
              ? null
              : () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final ok = await m.save(_note.text);
                  _note.clear();
                  messenger.showSnackBar(SnackBar(
                    content: Text(ok
                        ? 'Tersimpan dan tersinkron'
                        : 'Tersimpan di perangkat, akan dikirim saat online'),
                  ));
                },
        ),
        const SizedBox(height: 24),
        const Text('Catatan sebelumnya', style: PbText.h2),
        const SizedBox(height: 12),
        if (m.entries.isEmpty)
          const Text('Belum ada catatan. Mulai dari perasaan hari ini.', style: PbText.bodySecondary),
        for (final e in m.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PbCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 38,
                    decoration: BoxDecoration(color: PbColors.roseTint, borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.sentiment_satisfied_outlined, size: 20, color: PbColors.rose),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${fmtDate(parseIso(e.date))} • ${moodLabel(e.level)}', style: PbText.bodyBold),
                        if (e.note.isNotEmpty) Text(e.note, style: PbText.bodySecondary, maxLines: 2, overflow: TextOverflow.ellipsis),
                        if (!e.synced) ...[
                          const SizedBox(height: 6),
                          const PbStatusChip(label: 'Menunggu sinkron', kind: PbChipKind.pending),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
