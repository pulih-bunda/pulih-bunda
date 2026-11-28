import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../shared/theme/pb_theme.dart';
import '../../shared/widgets/pb_widgets.dart';
import '../auth/auth_provider.dart';
import '../profile/profile_screen.dart';

/// Peran suami: TIDAK memuat jurnal mood, data bayi, atau jadwal imunisasi ibu.
class HusbandShell extends StatefulWidget {
  const HusbandShell({super.key});
  @override
  State<HusbandShell> createState() => _HusbandShellState();
}

class _HusbandShellState extends State<HusbandShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _HusbandHome(onOpenTab: (i) => setState(() => _tab = i)),
      const _FussyBabyScreen(),
      const _SupportScreen(),
    ];
    return Scaffold(
      body: SafeArea(bottom: false, child: IndexedStack(index: _tab, children: pages)),
      bottomNavigationBar: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PbDisclaimer(),
            PbBottomNav(
              blue: true,
              index: _tab,
              onTap: (i) => setState(() => _tab = i),
              items: const [
                PbNavItem(Icons.home_outlined, 'Beranda'),
                PbNavItem(Icons.child_care, 'Bayi Rewel'),
                PbNavItem(Icons.favorite_border, 'Istri'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HusbandHome extends StatelessWidget {
  const _HusbandHome({required this.onOpenTab});
  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Row(
          children: [
            const Expanded(child: Text('Halo, Ayah', style: PbText.title)),
            PbAvatar(
              blue: true,
              initial: auth.initial,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileScreen())),
            ),
          ],
        ),
        const SizedBox(height: 20),
        // Satu ketukan menuju Pertolongan Pertama Bayi Rewel (US3).
        Material(
          color: PbColors.blue,
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => onOpenTab(1),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: PbColors.blue.withOpacity(0.25), offset: const Offset(0, 12), blurRadius: 20)],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), shape: BoxShape.circle),
                    child: const Icon(Icons.child_care, color: Colors.white),
                  ),
                  const SizedBox(height: 16),
                  Text('Pertolongan Pertama\nBayi Rewel', style: PbText.heroTitle.copyWith(fontSize: 34, height: 1.05)),
                  const SizedBox(height: 8),
                  Text('Langkah cepat saat bayi menangis', style: PbText.body.copyWith(color: Colors.white)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        PbCard(
          onTap: () => onOpenTab(2),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: PbColors.blueTint, borderRadius: BorderRadius.circular(14)),
                child: const Icon(Icons.lightbulb_outline, color: PbColors.blue),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tips mendampingi Bunda', style: PbText.h2),
                    SizedBox(height: 2),
                    Text('Cara mendukung saat Bunda sedang emosional', style: PbText.bodySecondary),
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

class _FussyBabyScreen extends StatefulWidget {
  const _FussyBabyScreen();
  @override
  State<_FussyBabyScreen> createState() => _FussyBabyScreenState();
}

class _FussyBabyScreenState extends State<_FussyBabyScreen> {
  static const _steps = <(String, IconData)>[
    ('Cek popok, apakah basah atau kotor', Icons.baby_changing_station),
    ('Apakah bayi lapar? Cek jadwal menyusu', Icons.water_drop_outlined),
    ('Cek suhu badan bayi dengan lembut', Icons.thermostat),
    ('Gendong atau bedong dengan nyaman', Icons.back_hand_outlined),
    ('Bantu sendawa setelah menyusu', Icons.air),
    ('Redupkan lampu dan kurangi suara', Icons.nightlight_outlined),
  ];
  final Set<int> _done = {};

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        const PbPageHeader(title: 'Bayi Rewel', showBack: false, blue: true),
        const Text('Tenang, Ayah. Coba satu per satu.', style: PbText.bodySecondary),
        const SizedBox(height: 16),
        for (var i = 0; i < _steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PbChecklistItem(
              blue: true,
              label: _steps[i].$1,
              icon: _steps[i].$2,
              checked: _done.contains(i),
              onTap: () => setState(() => _done.contains(i) ? _done.remove(i) : _done.add(i)),
            ),
          ),
        const SizedBox(height: 8),
        const PbMedicalAlert(
          blue: true,
          title: 'Segera hubungi bidan/dokter jika',
          text: 'Bayi demam, sulit bernapas, sangat lemas, atau tangisnya tidak reda dan tampak kesakitan.',
        ),
        const SizedBox(height: 12),
        const Text('Sumber rujukan: Kemenkes / IDAI (draf konten, perlu ditinjau tim)', style: PbText.caption),
      ],
    );
  }
}

class _SupportScreen extends StatefulWidget {
  const _SupportScreen();
  @override
  State<_SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<_SupportScreen> {
  static const _daily = <String>[
    'Tanyakan kabar Bunda dan dengarkan tanpa menghakimi',
    'Ambil alih satu tugas rumah hari ini',
    'Beri waktu Bunda beristirahat tanpa gangguan',
    'Temani saat kontrol ke bidan/dokter',
  ];
  final Set<int> _done = {};

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        const PbPageHeader(title: 'Mendampingi Bunda', showBack: false, blue: true),
        PbCard(
          color: PbColors.blueTint,
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Mengenal baby blues', style: PbText.h2),
              SizedBox(height: 8),
              Text(
                'Perubahan hormon setelah melahirkan bisa membuat Bunda mudah menangis atau cemas. Kehadiran dan dukungan Ayah sangat berarti.',
                style: PbText.body,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text('Dukungan harian', style: PbText.h2),
        const SizedBox(height: 12),
        for (var i = 0; i < _daily.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PbChecklistItem(
              blue: true,
              label: _daily[i],
              checked: _done.contains(i),
              onTap: () => setState(() => _done.contains(i) ? _done.remove(i) : _done.add(i)),
            ),
          ),
        const SizedBox(height: 8),
        const PbMedicalAlert(
          blue: true,
          title: 'Kapan perlu bantuan tenaga kesehatan',
          text: 'Jika sedih berlangsung lebih dari dua minggu atau Bunda berpikir menyakiti diri atau bayi, segera hubungi bidan/dokter.',
        ),
      ],
    );
  }
}
