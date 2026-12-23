import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_lock.dart';
import '../../shared/theme/pb_theme.dart';
import '../../shared/widgets/pb_widgets.dart';
import '../auth/auth_provider.dart';

/// Layar kunci penuh saat aplikasi dibuka kembali dan PIN aktif.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});
  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final _pin = TextEditingController();
  String? _error;
  bool _busy = false;
  bool _canBio = false;

  @override
  void initState() {
    super.initState();
    AppLock.instance.canUseBiometric().then((v) {
      if (mounted) setState(() => _canBio = v);
    });
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _unlockPin() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await AppLock.instance.verifyPin(_pin.text.trim());
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!ok) _error = 'PIN salah';
    });
  }

  Future<void> _unlockBio() async {
    final ok = await AppLock.instance.unlockWithBiometric();
    if (!ok && mounted) setState(() => _error = 'Verifikasi biometrik gagal');
  }

  Future<void> _signOut() async {
    await context.read<AuthProvider>().signOut();
  }

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<AppLock>();
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 72),
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(color: PbColors.rose, borderRadius: BorderRadius.circular(24)),
                  child: const Icon(Icons.lock_outline, color: Colors.white, size: 34),
                ),
              ),
              const SizedBox(height: 24),
              const Center(child: Text('PulihBunda terkunci', style: PbText.title)),
              const SizedBox(height: 8),
              const Center(
                child: Text('Masukkan PIN untuk membuka kembali', style: PbText.bodySecondary),
              ),
              const SizedBox(height: 28),
              PbTextField(
                label: 'PIN',
                hint: '4-6 angka',
                controller: _pin,
                obscure: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                errorText: _error,
                suffix: IconButton(
                  tooltip: 'Buka kunci',
                  icon: const Icon(Icons.arrow_forward, color: PbColors.rose),
                  onPressed: _unlockPin,
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              PbPrimaryButton(label: 'Buka', loading: _busy, onPressed: _unlockPin),
              if (lock.biometricEnabled && _canBio) ...[
                const SizedBox(height: 12),
                PbSecondaryButton(label: 'Buka dengan biometrik', onPressed: _unlockBio),
              ],
              const SizedBox(height: 20),
              Center(
                child: TextButton(
                  onPressed: _signOut,
                  child: const Text('Lupa PIN? Keluar dari akun', style: TextStyle(color: PbColors.rose)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pengaturan kunci aplikasi: PIN dan biometrik.
class AppLockSettingsScreen extends StatefulWidget {
  const AppLockSettingsScreen({super.key});
  @override
  State<AppLockSettingsScreen> createState() => _AppLockSettingsScreenState();
}

class _AppLockSettingsScreenState extends State<AppLockSettingsScreen> {
  final _pin = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  bool _busy = false;
  bool _canBio = false;

  @override
  void initState() {
    super.initState();
    AppLock.instance.canUseBiometric().then((v) {
      if (mounted) setState(() => _canBio = v);
    });
  }

  @override
  void dispose() {
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _savePin() async {
    final pin = _pin.text.trim();
    if (!RegExp(r'^\d{4,6}$').hasMatch(pin)) {
      setState(() => _error = 'PIN harus 4-6 angka');
      return;
    }
    if (pin != _confirm.text.trim()) {
      setState(() => _error = 'Konfirmasi PIN belum sama');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    await AppLock.instance.setPin(pin);
    if (!mounted) return;
    setState(() => _busy = false);
    _pin.clear();
    _confirm.clear();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN aplikasi tersimpan')));
  }

  Future<void> _remove() async {
    await AppLock.instance.removePin();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kunci aplikasi dimatikan')));
  }

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<AppLock>();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              const PbPageHeader(title: 'Kunci Aplikasi'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 16),
                  children: [
                    PbCard(
                      color: PbColors.roseTint,
                      child: Row(
                        children: [
                          const Icon(Icons.lock_outline, color: PbColors.rose),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              lock.hasPin
                                  ? 'Kunci aplikasi aktif. PIN diminta saat aplikasi dibuka kembali.'
                                  : 'Kunci aplikasi nonaktif. Aktifkan PIN agar data lebih aman bila perangkat dipinjam.',
                              style: PbText.body,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(lock.hasPin ? 'Ubah PIN' : 'Buat PIN', style: PbText.h2),
                    const SizedBox(height: 12),
                    PbTextField(
                      label: 'PIN baru',
                      hint: '4-6 angka',
                      controller: _pin,
                      obscure: true,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    PbTextField(
                      label: 'Ulangi PIN',
                      hint: '4-6 angka',
                      controller: _confirm,
                      obscure: true,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      errorText: _error,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 16),
                    PbPrimaryButton(label: 'Simpan PIN', loading: _busy, onPressed: _savePin),
                    if (lock.hasPin) ...[
                      const SizedBox(height: 12),
                      PbSecondaryButton(label: 'Matikan kunci aplikasi', onPressed: _remove),
                      const SizedBox(height: 20),
                      PbCard(
                        child: Row(
                          children: [
                            const Icon(Icons.fingerprint, color: PbColors.rose),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Buka dengan biometrik', style: PbText.bodyBold),
                                  Text('Sidik jari atau wajah yang terdaftar di perangkat', style: PbText.caption),
                                ],
                              ),
                            ),
                            PbSwitch(
                              value: lock.biometricEnabled,
                              label: 'Buka dengan biometrik',
                              onChanged: _canBio
                                  ? (v) async {
                                      if (v) {
                                        final ok = await lock.authenticateBiometric();
                                        if (!ok) return;
                                        await lock.setBiometricEnabled(true);
                                      } else {
                                        await lock.setBiometricEnabled(false);
                                      }
                                    }
                                  : (_) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Biometrik belum tersedia/terdaftar di perangkat ini')),
                                      );
                                    },
                            ),
                          ],
                        ),
                      ),
                    ],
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
