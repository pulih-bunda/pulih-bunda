import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/format.dart';
import '../../shared/theme/pb_theme.dart';
import '../../shared/widgets/pb_widgets.dart';
import '../auth/auth_provider.dart';
import '../immunization/immunization_provider.dart';
import '../sync/sync_service.dart';
import 'app_lock_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _syncing = false;

  Future<void> _editName(AuthProvider auth) async {
    final ctl = TextEditingController(text: auth.name);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah nama'),
        content: TextField(
          controller: ctl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Nama lengkap'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ctl.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    ctl.dispose();
    if (name == null || name.isEmpty || name == auth.name) return;
    await auth.updateName(name);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nama diperbarui')));
  }

  Future<void> _editBaby(AuthProvider auth) async {
    final nameCtl = TextEditingController(text: auth.babyName);
    final birthCtl = TextEditingController(text: fmtDate(auth.babyBirth));
    var birth = auth.babyBirth;
    var gender = auth.babyGender;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          Future<void> pick() async {
            final now = DateTime.now();
            final d = await showDatePicker(
              context: ctx,
              initialDate: birth,
              firstDate: DateTime(now.year - 3),
              lastDate: now,
            );
            if (d == null) return;
            setLocal(() {
              birth = d;
              birthCtl.text = fmtDate(d);
            });
          }

          return AlertDialog(
            title: const Text('Ubah profil bayi'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Nama anak'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: birthCtl,
                    readOnly: true,
                    onTap: pick,
                    decoration: const InputDecoration(labelText: 'Tanggal lahir', suffixIcon: Icon(Icons.calendar_today_outlined, size: 20)),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      for (final g in const ['laki-laki', 'perempuan']) ...[
                        Expanded(
                          child: ChoiceChip(
                            label: Text(g == 'laki-laki' ? 'Laki-laki' : 'Perempuan'),
                            selected: gender == g,
                            onSelected: (_) => setLocal(() => gender = g),
                          ),
                        ),
                        if (g == 'laki-laki') const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
            ],
          );
        },
      ),
    );
    if (saved != true) {
      nameCtl.dispose();
      birthCtl.dispose();
      return;
    }
    final name = nameCtl.text.trim();
    nameCtl.dispose();
    birthCtl.dispose();
    if (name.isEmpty) return;
    final imun = context.read<ImmunizationProvider>();
    await auth.saveChild(name: name, birth: birth, gender: gender);
    final childId = auth.childId;
    if (childId != null && mounted) await imun.ensureSetup(childId, auth.babyBirth);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(SyncService.instance.lastError == null
          ? 'Profil bayi diperbarui'
          : 'Profil bayi tersimpan di perangkat, menunggu sinkron')),
    );
  }

  Future<void> _changePassword() async {
    final pass = TextEditingController();
    final confirm = TextEditingController();
    String? error;
    var busy = false;
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Ubah kata sandi'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: pass,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Kata sandi baru', hintText: 'Minimal 8 karakter'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirm,
                obscureText: true,
                decoration: InputDecoration(labelText: 'Ulangi kata sandi baru', errorText: error),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (pass.text.length < 8) {
                        setLocal(() => error = 'Kata sandi minimal 8 karakter');
                        return;
                      }
                      if (pass.text != confirm.text) {
                        setLocal(() => error = 'Konfirmasi belum sama');
                        return;
                      }
                      setLocal(() {
                        busy = true;
                        error = null;
                      });
                      final err = await context.read<AuthProvider>().changePassword(pass.text);
                      if (!ctx.mounted) return;
                      if (err != null) {
                        setLocal(() {
                          busy = false;
                          error = err;
                        });
                        return;
                      }
                      Navigator.pop(ctx, true);
                    },
              child: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    pass.dispose();
    confirm.dispose();
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kata sandi diperbarui')));
    }
  }

  Future<void> _signOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Data di perangkat ini akan dihapus. Data yang sudah tersinkron tetap aman di cloud dan bisa diunduh lagi saat masuk kembali.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Keluar')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final auth = context.read<AuthProvider>();
    Navigator.of(context).popUntil((r) => r.isFirst);
    await auth.signOut();
  }

  Future<void> _deleteAccount() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus akun permanen?'),
        content: const Text('Seluruh data akun (profil, bayi, mood, imunisasi, stimulasi, dan checklist) akan dihapus dari cloud dan perangkat. Tindakan ini tidak dapat dibatalkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus akun', style: TextStyle(color: PbColors.roseDeep)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _syncing = true);
    final auth = context.read<AuthProvider>();
    final err = await auth.deleteAccount();
    if (!mounted) return;
    setState(() => _syncing = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    Navigator.of(context).popUntil((r) => r.isFirst);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Akun dan data telah dihapus')));
  }

  Future<void> _syncNow(AuthProvider auth) async {
    setState(() => _syncing = true);
    final ok = await auth.syncNow();
    if (!mounted) return;
    setState(() => _syncing = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? 'Data tersinkron dengan cloud' : (SyncService.instance.lastError ?? 'Sinkron gagal')),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final sync = context.watch<SyncService>();
    final isIbu = auth.role == UserRole.ibu;
    final blue = !isIbu;

    final String syncLabel;
    final PbChipKind syncKind;
    if (sync.syncing) {
      syncLabel = 'Menyinkronkan...';
      syncKind = PbChipKind.pending;
    } else if (sync.lastError != null) {
      syncLabel = sync.hasSession ? 'Gagal sinkron' : 'Offline';
      syncKind = PbChipKind.pending;
    } else if (sync.lastSyncedAt != null) {
      syncLabel = 'Tersinkron';
      syncKind = PbChipKind.done;
    } else {
      syncLabel = 'Belum tersinkron';
      syncKind = PbChipKind.upcoming;
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              PbPageHeader(title: 'Profil', blue: blue),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 16),
                  children: [
                    Center(child: PbAvatar(initial: auth.initial, blue: blue, size: 80)),
                    const SizedBox(height: 12),
                    Center(child: Text(auth.name, style: PbText.h2.copyWith(fontSize: 20))),
                    Center(child: Text(auth.email, style: PbText.bodySecondary)),
                    const SizedBox(height: 8),
                    Center(child: PbStatusChip(label: auth.roleLabel, kind: blue ? PbChipKind.done : PbChipKind.upcoming)),
                    const SizedBox(height: 20),
                    if (isIbu) ...[
                      PbCard(
                        onTap: () => _editBaby(auth),
                        child: Row(
                          children: [
                            const Icon(Icons.child_care, color: PbColors.rose),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(auth.babyName, style: PbText.value),
                                  Text(
                                    'Lahir ${fmtDate(auth.babyBirth)} · ${auth.babyGender == 'laki-laki' ? 'Laki-laki' : 'Perempuan'}',
                                    style: PbText.caption,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.edit_outlined, size: 20, color: PbColors.secondary),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    PbCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.cloud_sync_outlined, color: PbColors.rose, size: 20),
                              const SizedBox(width: 10),
                              const Expanded(child: Text('Sinkronisasi data', style: PbText.bodyBold)),
                              PbStatusChip(label: syncLabel, kind: syncKind),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            sync.lastError != null
                                ? sync.lastError!
                                : sync.lastSyncedAt != null
                                    ? 'Terakhir tersinkron: ${fmtDate(sync.lastSyncedAt!.toLocal())} pukul ${sync.lastSyncedAt!.toLocal().hour.toString().padLeft(2, '0')}:${sync.lastSyncedAt!.toLocal().minute.toString().padLeft(2, '0')}'
                                    : 'Data disimpan di perangkat lalu dikirim otomatis saat online.',
                            style: PbText.caption,
                          ),
                          const SizedBox(height: 12),
                          PbSecondaryButton(
                            label: sync.syncing || _syncing ? 'Menyinkronkan...' : 'Sinkronkan sekarang',
                            onPressed: (sync.syncing || _syncing) ? null : () => _syncNow(auth),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    PbCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          _Row(
                            icon: Icons.badge_outlined,
                            label: 'Ubah Nama Profil',
                            onTap: () => _editName(auth),
                          ),
                          const Divider(height: 1, color: PbColors.border),
                          _Row(
                            icon: Icons.lock_outline,
                            label: 'Ubah Kata Sandi',
                            onTap: _changePassword,
                          ),
                          const Divider(height: 1, color: PbColors.border),
                          _Row(
                            icon: Icons.fingerprint,
                            label: 'Kunci Aplikasi (PIN / Biometrik)',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const AppLockSettingsScreen()),
                            ),
                          ),
                          const Divider(height: 1, color: PbColors.border),
                          _Row(
                            icon: Icons.shield_outlined,
                            label: 'Kebijakan Privasi',
                            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PrivacyScreen())),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    PbSecondaryButton(label: 'Keluar', onPressed: _signOut),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _syncing ? null : _deleteAccount,
                      child: const Text('Hapus akun permanen', style: TextStyle(color: PbColors.roseDeep)),
                    ),
                    const SizedBox(height: 8),
                    const Center(child: Text('PulihBunda v1.0.0', style: PbText.caption)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(icon, size: 20, color: PbColors.rose),
                const SizedBox(width: 12),
                Expanded(child: Text(label, style: PbText.bodyBold)),
                const Icon(Icons.chevron_right, color: PbColors.secondary),
              ],
            ),
          ),
        ),
      );
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  static const _items = <(IconData, String, String)>[
    (Icons.person_outline, 'Data yang disimpan', 'Nama, email, peran, data bayi (nama, tanggal lahir, jenis kelamin), catatan mood, jadwal imunisasi, progres stimulasi, checklist, dan milestone.'),
    (Icons.cloud_outlined, 'Penyimpanan & sinkronisasi', 'Data disimpan di perangkat dalam basis data SQLite terenkripsi (SQLCipher) dan disinkronkan ke server Supabase milik aplikasi melalui koneksi HTTPS terenkripsi.'),
    (Icons.lock_outline, 'Keamanan', 'Kata sandi dikelola oleh Supabase Auth dan tidak pernah disimpan di aplikasi. Aplikasi juga dapat dikunci dengan PIN atau biometrik perangkat.'),
    (Icons.shield_outlined, 'Pemisahan akun', 'Setiap akun hanya dapat mengakses datanya sendiri sesuai aturan keamanan baris (Row Level Security) di server. Akun suami tidak dapat melihat jurnal mood maupun data bayi milik akun ibu.'),
    (Icons.delete_outline, 'Kendali pengguna', 'Bunda dapat keluar (menghapus data dari perangkat) atau menghapus akun beserta seluruh data di cloud secara permanen kapan saja melalui halaman Profil.'),
    (Icons.info_outline, 'Batas layanan', 'PulihBunda adalah pendamping edukasi dan pengingat, bukan alat diagnosis atau pengganti konsultasi bidan/dokter.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              const PbPageHeader(title: 'Kebijakan Privasi'),
              Expanded(
                child: ListView(
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Terakhir diperbarui: Desember 2026. Konten edukasi masih berstatus draf dan akan ditinjau tenaga kesehatan.',
                        style: PbText.caption,
                      ),
                    ),
                    for (final i in _items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: PbCard(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(i.$1, color: PbColors.rose),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(i.$2, style: PbText.h2),
                                    const SizedBox(height: 4),
                                    Text(i.$3, style: PbText.bodySecondary),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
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
