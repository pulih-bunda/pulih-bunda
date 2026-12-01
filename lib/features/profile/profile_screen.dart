import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/format.dart';
import '../../core/sim.dart';
import '../../shared/theme/pb_theme.dart';
import '../../shared/widgets/pb_widgets.dart';
import '../auth/auth_provider.dart';
import '../mood/mood_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isIbu = auth.role == UserRole.ibu;
    final blue = !isIbu;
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
                        child: Row(
                          children: [
                            const Icon(Icons.child_care, color: PbColors.rose),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(auth.babyName, style: PbText.value),
                                  Text('Lahir ${fmtDate(auth.babyBirth)}', style: PbText.caption),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    PbCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          _Row(
                            icon: Icons.lock_outline,
                            label: 'Ubah Kata Sandi',
                            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Belum tersedia di prototype ini')),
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
                    const Text('Mode simulasi server (demo)', style: PbText.h2),
                    const SizedBox(height: 4),
                    const Text(
                      'Dipakai untuk memperagakan state offline, timeout, conflict, dan error. Hapus sebelum rilis.',
                      style: PbText.caption,
                    ),
                    const SizedBox(height: 8),
                    PbCard(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        children: [
                          for (final m in SimMode.values)
                            RadioListTile<SimMode>(
                              value: m,
                              groupValue: SimServer.mode,
                              activeColor: PbColors.rose,
                              title: Text(SimServer.label(m), style: PbText.body),
                              onChanged: (v) {
                                if (v == null) return;
                                setState(() => SimServer.mode = v);
                                if (v == SimMode.normal) context.read<MoodProvider>().sync();
                              },
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    PbSecondaryButton(
                      label: 'Keluar',
                      onPressed: () {
                        final a = context.read<AuthProvider>();
                        Navigator.of(context).popUntil((r) => r.isFirst);
                        a.signOut();
                      },
                    ),
                    const SizedBox(height: 12),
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
    (Icons.person_outline, 'Data pribadi', 'Kami menyimpan nama, email, data bayi, dan catatan mood Bunda.'),
    (Icons.auto_awesome_outlined, 'Penggunaan', 'Data dipakai untuk jadwal imunisasi, pengingat, dan jurnal. Tidak untuk diagnosis.'),
    (Icons.lock_outline, 'Keamanan', 'Data disimpan privat di perangkat dan dikirim lewat koneksi terenkripsi.'),
    (Icons.shield_outlined, 'Perlindungan', 'Akun suami tidak dapat melihat jurnal mood maupun data bayi Bunda.'),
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
