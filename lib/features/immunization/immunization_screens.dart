import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../shared/theme/pb_theme.dart';
import '../../shared/widgets/pb_widgets.dart';
import '../auth/auth_provider.dart';
import 'immunization_provider.dart';
import 'immunization_repository.dart';

const kRouteS02 = 's02';

Route<T> _route<T>(Widget w, [String? name]) =>
    MaterialPageRoute<T>(builder: (_) => w, settings: RouteSettings(name: name));

class _Shell extends StatelessWidget {
  const _Shell({required this.title, required this.children, this.bottom, this.onBack, this.showBack = true});
  final String title;
  final List<Widget> children;
  final Widget? bottom;
  final VoidCallback? onBack;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              PbPageHeader(title: title, onBack: onBack, showBack: showBack),
              Expanded(
                child: ListView(padding: const EdgeInsets.only(top: 8, bottom: 16), children: children),
              ),
              if (bottom != null) bottom!,
              const PbDisclaimer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value, {this.icon});
  final String label;
  final String value;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Row(
        children: [
          if (icon != null) ...[Icon(icon, size: 20, color: PbColors.rose), const SizedBox(width: 12)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: PbText.caption),
                const SizedBox(height: 2),
                Text(value, style: PbText.value),
              ],
            ),
          ),
        ],
      );
}

class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) =>
      const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Divider(height: 1, color: PbColors.border));
}

/// S02 - Jadwal Imunisasi
class ImmunizationListScreen extends StatelessWidget {
  const ImmunizationListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ImmunizationProvider>();
    final items = p.items;
    return _Shell(
      title: 'Jadwal Imunisasi',
      children: [
        PbCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: PbColors.roseTint, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.notifications_none, size: 22, color: PbColors.rose),
              ),
              const SizedBox(width: 12),
              const Expanded(child: Text('Aktifkan pengingat', style: PbText.bodyBold)),
              PbSwitch(value: p.reminderOn, onChanged: p.setReminder, label: 'Aktifkan pengingat'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (items.isEmpty) const Center(child: CircularProgressIndicator()),
        for (var i = 0; i < items.length; i++) _TimelineEntry(item: items[i], isFirst: i == 0, isLast: i == items.length - 1),
      ],
    );
  }
}

class _TimelineEntry extends StatelessWidget {
  const _TimelineEntry({required this.item, required this.isFirst, required this.isLast});
  final Immunization item;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final PbChipKind kind;
    final String label;
    if (item.isDone) {
      kind = PbChipKind.done;
      label = 'Selesai';
    } else if (item.isPending) {
      kind = PbChipKind.pending;
      label = 'Menunggu sinkron';
    } else {
      kind = PbChipKind.upcoming;
      label = 'Akan datang';
    }
    return SizedBox(
      height: 84,
      child: Stack(
        children: [
          Positioned(
            left: 11,
            top: isFirst ? 42 : 0,
            bottom: isLast ? 42 : 0,
            child: Container(width: 2, color: PbColors.border),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: item.isDone
                      ? Container(
                          width: 24,
                          height: 24,
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: PbColors.blue),
                          child: const Icon(Icons.check, size: 14, color: Colors.white),
                        )
                      : Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: PbColors.background,
                            border: Border.all(color: PbColors.rose, width: 1.5),
                          ),
                          child: Center(
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(shape: BoxShape.circle, color: PbColors.rose),
                            ),
                          ),
                        ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: PbCard(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    onTap: () => Navigator.of(context).push(
                      item.isDone ? _route(StatusScreen(itemId: item.id)) : _route(VaccineDetailScreen(itemId: item.id)),
                    ),
                    child: SizedBox(
                      height: 70,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(ageLabel(item.ageMonths), style: PbText.caption),
                                const SizedBox(height: 2),
                                Text(item.name, style: PbText.bodyBold, maxLines: 2, overflow: TextOverflow.ellipsis),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          PbStatusChip(label: label, kind: kind),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// S03 - Detail dan Pilih Vaksin
class VaccineDetailScreen extends StatelessWidget {
  const VaccineDetailScreen({super.key, required this.itemId});
  final String itemId;

  @override
  Widget build(BuildContext context) {
    final item = context.watch<ImmunizationProvider>().byId(itemId);
    if (item == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final pending = item.isPending;
    return _Shell(
      title: 'Detail Vaksin',
      children: [
        PbCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PbStatusChip(
                label: pending ? 'Menunggu sinkron' : 'Akan datang',
                kind: pending ? PbChipKind.pending : PbChipKind.upcoming,
              ),
              const SizedBox(height: 16),
              Text(item.name, style: PbText.h2.copyWith(fontSize: 20)),
              const SizedBox(height: 16),
              _InfoRow('Usia rekomendasi', ageLabel(item.ageMonths)),
              const SizedBox(height: 12),
              _InfoRow('Jadwal', fmtDate(parseIso(item.dueDate))),
              const _Divider(),
              Text('Sumber: ${item.source}', style: PbText.caption),
            ],
          ),
        ),
      ],
      bottom: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: PbPrimaryButton(
          label: pending ? 'Lihat status pengiriman' : 'Tandai sudah diimunisasi',
          icon: pending ? null : Icons.vaccines_outlined,
          onPressed: () {
            if (pending) {
              Navigator.of(context).push(_route(ConfirmScreen(
                itemId: item.id,
                date: parseIso(item.givenDate!),
                place: item.place ?? '',
                startPhase: ConfirmPhase.offline,
              )));
            } else {
              Navigator.of(context).push(_route(DateInputScreen(itemId: item.id)));
            }
          },
        ),
      ),
    );
  }
}

/// S04 - Form Tanggal dan Tempat
class DateInputScreen extends StatefulWidget {
  const DateInputScreen({super.key, required this.itemId});
  final String itemId;
  @override
  State<DateInputScreen> createState() => _DateInputScreenState();
}

class _DateInputScreenState extends State<DateInputScreen> {
  DateTime? _date;
  final _dateCtl = TextEditingController();
  final _place = TextEditingController();
  bool _dateTouched = false;
  bool _placeTouched = false;

  @override
  void dispose() {
    _place.dispose();
    _dateCtl.dispose();
    super.dispose();
  }

  bool get _dirty => _date != null || _place.text.trim().isNotEmpty;

  String? _dateError(DateTime birth) {
    if (_date == null) return _dateTouched || _placeTouched ? 'Tanggal wajib diisi' : null;
    final d = dateOnly(_date!);
    if (d.isBefore(dateOnly(birth))) return 'Tanggal tidak boleh sebelum tanggal lahir bayi';
    if (d.isAfter(dateOnly(DateTime.now()))) return 'Tanggal tidak boleh melewati hari ini';
    return null;
  }

  String? get _placeError {
    if (_place.text.trim().isEmpty) return _placeTouched ? 'Tempat wajib diisi' : null;
    return null;
  }

  bool _valid(DateTime birth) =>
      _date != null && _dateError(birth) == null && _place.text.trim().isNotEmpty && _place.text.trim().length <= 60;

  Future<void> _pick(DateTime birth) async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(birth.year, birth.month, birth.day),
      lastDate: now,
    );
    setState(() {
      _dateTouched = true;
      if (d != null) {
        _date = d;
        _dateCtl.text = fmtDate(d);
      }
    });
  }

  Future<bool> _confirmExit() async {
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Keluar tanpa menyimpan?'),
        content: const Text('Isian yang sudah Bunda masukkan akan hilang.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Tidak')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ya')),
        ],
      ),
    );
    return r ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final birth = context.read<AuthProvider>().babyBirth;
    final item = context.read<ImmunizationProvider>().byId(widget.itemId);
    final valid = _valid(birth);
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (await _confirmExit()) nav.popUntil((r) => r.settings.name == kRouteS02 || r.isFirst);
      },
      child: _Shell(
        title: 'Catat Imunisasi',
        onBack: () async {
          final nav = Navigator.of(context);
          if (!_dirty || await _confirmExit()) nav.popUntil((r) => r.settings.name == kRouteS02 || r.isFirst);
        },
        children: [
          if (item != null) Padding(padding: const EdgeInsets.only(bottom: 16), child: Text(item.name, style: PbText.h2)),
          PbTextField(
            label: 'Tanggal imunisasi',
            hint: 'Pilih tanggal',
            controller: _dateCtl,
            readOnly: true,
            onTap: () => _pick(birth),
            errorText: _dateError(birth),
            prefix: const Icon(Icons.calendar_today_outlined, size: 20, color: PbColors.rose),
          ),
          const SizedBox(height: 16),
          PbTextField(
            label: 'Tempat',
            hint: 'Contoh: Posyandu Melati',
            controller: _place,
            maxLength: 60,
            errorText: _placeError,
            prefix: const Icon(Icons.place_outlined, size: 20, color: PbColors.rose),
            onChanged: (_) => setState(() => _placeTouched = true),
          ),
        ],
        bottom: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: PbPrimaryButton(
            label: 'Lanjut',
            onPressed: valid
                ? () => Navigator.of(context).push(_route(ConfirmScreen(
                      itemId: widget.itemId,
                      date: _date!,
                      place: _place.text.trim(),
                    )))
                : null,
          ),
        ),
      ),
    );
  }
}

enum ConfirmPhase { idle, loading, offline, conflict, timeout, error }

/// S05 - Konfirmasi (idle, loading, offline, conflict, timeout, error)
class ConfirmScreen extends StatefulWidget {
  const ConfirmScreen({
    super.key,
    required this.itemId,
    required this.date,
    required this.place,
    this.startPhase = ConfirmPhase.idle,
  });
  final String itemId;
  final DateTime date;
  final String place;
  final ConfirmPhase startPhase;
  @override
  State<ConfirmScreen> createState() => _ConfirmScreenState();
}

class _ConfirmScreenState extends State<ConfirmScreen> {
  late ConfirmPhase _phase = widget.startPhase;
  SubmitResult? _conflict;

  Future<void> _send(Future<SubmitResult> Function() action) async {
    final ip = context.read<ImmunizationProvider>();
    setState(() => _phase = ConfirmPhase.loading);
    final r = await action();
    if (!mounted) return;
    switch (r.status) {
      case SubmitStatus.success:
        _goStatus();
      case SubmitStatus.queued:
        setState(() => _phase = ConfirmPhase.offline);
      case SubmitStatus.conflict:
        setState(() {
          _conflict = r;
          _phase = ConfirmPhase.conflict;
        });
      case SubmitStatus.error:
        setState(() => _phase = ConfirmPhase.error);
      case SubmitStatus.timeout:
        // Jangan menyatakan gagal: cek status ke server dulu.
        setState(() => _phase = ConfirmPhase.timeout);
        final ok = await ip.checkStatus(widget.itemId);
        if (!mounted) return;
        if (ok) {
          _goStatus();
        } else {
          setState(() => _phase = ConfirmPhase.error);
        }
    }
  }

  void _submit() {
    final ip = context.read<ImmunizationProvider>();
    _send(() => ip.mark(widget.itemId, widget.date, widget.place));
  }

  void _resend() {
    final ip = context.read<ImmunizationProvider>();
    _send(() => ip.resend(widget.itemId));
  }

  void _goStatus() {
    Navigator.of(context).pushAndRemoveUntil(
      _route(StatusScreen(itemId: widget.itemId), 's06'),
      (r) => r.settings.name == kRouteS02 || r.isFirst,
    );
  }

  Future<void> _useServer() async {
    final c = _conflict;
    if (c == null) return;
    final ip = context.read<ImmunizationProvider>();
    await ip.acceptServer(widget.itemId, c.serverDate!, c.serverPlace!);
    if (mounted) _goStatus();
  }

  void _home() => Navigator.of(context).popUntil((r) => r.isFirst);

  @override
  Widget build(BuildContext context) {
    final item = context.watch<ImmunizationProvider>().byId(widget.itemId);
    final name = item?.name ?? '';

    if (_phase == ConfirmPhase.timeout) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                const Spacer(),
                const SizedBox(width: 48, height: 48, child: CircularProgressIndicator(color: PbColors.rose)),
                const SizedBox(height: 20),
                Text('Memeriksa status', style: PbText.h2.copyWith(fontSize: 20)),
                const SizedBox(height: 8),
                const Text(
                  'Data Bunda aman. Kami memastikan apakah sudah tercatat.',
                  textAlign: TextAlign.center,
                  style: PbText.bodySecondary,
                ),
                const Spacer(),
                PbSecondaryButton(label: 'Kembali ke beranda', onPressed: _home),
                const PbDisclaimer(),
              ],
            ),
          ),
        ),
      );
    }

    final conflict = _phase == ConfirmPhase.conflict;
    final summaryDate = conflict ? fmtDate(parseIso(_conflict!.serverDate!)) : fmtDate(widget.date);
    final summaryPlace = conflict ? _conflict!.serverPlace! : widget.place;

    Widget bottom;
    switch (_phase) {
      case ConfirmPhase.idle:
      case ConfirmPhase.loading:
        bottom = Column(mainAxisSize: MainAxisSize.min, children: [
          PbSecondaryButton(label: 'Ubah', onPressed: _phase == ConfirmPhase.loading ? null : () => Navigator.of(context).maybePop()),
          const SizedBox(height: 12),
          PbPrimaryButton(
            label: _phase == ConfirmPhase.loading ? 'Menyimpan' : 'Konfirmasi',
            loading: _phase == ConfirmPhase.loading,
            onPressed: _submit,
          ),
        ]);
      case ConfirmPhase.offline:
        bottom = Column(mainAxisSize: MainAxisSize.min, children: [
          PbSecondaryButton(label: 'Kembali ke beranda', onPressed: _home),
          const SizedBox(height: 12),
          // Teks sengaja bukan "Coba lagi" agar tidak terkesan data belum tersimpan.
          PbPrimaryButton(label: 'Kirim sekarang', onPressed: _resend),
        ]);
      case ConfirmPhase.conflict:
        bottom = Column(mainAxisSize: MainAxisSize.min, children: [
          PbSecondaryButton(
            label: 'Periksa jadwal',
            onPressed: () {
              context.read<ImmunizationProvider>().load();
              Navigator.of(context).popUntil((r) => r.settings.name == kRouteS02 || r.isFirst);
            },
          ),
          const SizedBox(height: 12),
          PbPrimaryButton(label: 'Pakai data server', onPressed: _useServer),
        ]);
      case ConfirmPhase.error:
      case ConfirmPhase.timeout:
        bottom = Column(mainAxisSize: MainAxisSize.min, children: [
          PbSecondaryButton(label: 'Kembali ke beranda', onPressed: _home),
          const SizedBox(height: 12),
          PbPrimaryButton(label: 'Coba lagi', onPressed: _resend),
        ]);
    }

    return _Shell(
      title: 'Periksa Kembali',
      onBack: _phase == ConfirmPhase.loading ? () {} : null,
      children: [
        if (_phase == ConfirmPhase.offline) const PbOfflineBanner(),
        if (_phase == ConfirmPhase.error)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: PbColors.roseTint,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: PbColors.border),
            ),
            child: const Text(
              'Penandaan belum tersimpan di server. Isian Bunda masih aman di perangkat, silakan coba lagi.',
              style: PbText.body,
            ),
          ),
        if (conflict)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: PbColors.roseTint,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: PbColors.border),
            ),
            child: const Text('Jadwal ini sudah ditandai Sudah dari perangkat lain.', style: PbText.bodyBold),
          ),
        if (_phase != ConfirmPhase.idle && _phase != ConfirmPhase.loading) const SizedBox(height: 16),
        PbCard(
          child: Column(
            children: [
              _InfoRow('Vaksin', name),
              const _Divider(),
              _InfoRow(conflict ? 'Tanggal dari server' : 'Tanggal imunisasi', summaryDate, icon: Icons.calendar_today_outlined),
              const _Divider(),
              _InfoRow(conflict ? 'Tempat dari server' : 'Tempat', summaryPlace, icon: Icons.place_outlined),
            ],
          ),
        ),
      ],
      bottom: Padding(padding: const EdgeInsets.only(top: 8), child: bottom),
    );
  }
}

/// S06 - Status dan Riwayat
class StatusScreen extends StatelessWidget {
  const StatusScreen({super.key, required this.itemId});
  final String itemId;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ImmunizationProvider>();
    final item = p.byId(itemId);
    if (item == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final next = p.nextAfter(itemId);
    return _Shell(
      title: 'Status Imunisasi',
      children: [
        PbCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: PbColors.blueTint),
                    child: const Icon(Icons.check, size: 24, color: PbColors.blue),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Imunisasi tercatat', style: PbText.value),
                        const SizedBox(height: 6),
                        PbStatusChip(label: item.isDone ? 'Sudah' : 'Menunggu sinkron', kind: item.isDone ? PbChipKind.done : PbChipKind.pending),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(item.name, style: PbText.h2.copyWith(fontSize: 20)),
              const _Divider(),
              _InfoRow('Tanggal imunisasi', item.givenDate == null ? '-' : fmtDate(parseIso(item.givenDate!)), icon: Icons.calendar_today_outlined),
              const SizedBox(height: 12),
              _InfoRow('Tempat', item.place ?? '-', icon: Icons.place_outlined),
            ],
          ),
        ),
        const SizedBox(height: 16),
        PbCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Imunisasi berikutnya:', style: PbText.bodySecondary),
              const SizedBox(height: 6),
              Text(next == null ? 'Semua jadwal pada daftar sudah selesai' : '${next.name} (${ageLabel(next.ageMonths)})', style: PbText.value),
              const _Divider(),
              Row(
                children: [
                  const Expanded(child: Text('Aktifkan pengingat', style: PbText.bodyBold)),
                  PbSwitch(value: p.reminderOn, onChanged: p.setReminder, label: 'Aktifkan pengingat'),
                ],
              ),
            ],
          ),
        ),
      ],
      bottom: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: PbPrimaryButton(
          label: 'Kembali ke beranda',
          onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
        ),
      ),
    );
  }
}
