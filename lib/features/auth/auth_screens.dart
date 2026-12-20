import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/format.dart';
import '../../shared/theme/pb_theme.dart';
import '../../shared/widgets/pb_widgets.dart';
import '../immunization/immunization_provider.dart';
import 'auth_provider.dart';

final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

class _AuthScaffold extends StatelessWidget {
  const _AuthScaffold({required this.child, this.showBack = true, this.bottom});
  final Widget child;
  final bool showBack;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            right: -60,
            top: -70,
            child: Container(
              width: 213,
              height: 213,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: PbColors.roseTint),
            ),
          ),
          Positioned(
            right: 40,
            top: 114,
            child: Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(shape: BoxShape.circle, color: PbColors.rose.withOpacity(0.15)),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (showBack) const PbPageHeader(title: ''),
                  child,
                  const SizedBox(height: 24),
                  if (bottom != null) bottom!,
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({this.size = 56});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: PbColors.rose, borderRadius: BorderRadius.circular(size * 0.3)),
        child: Icon(Icons.spa_outlined, color: Colors.white, size: size * 0.55),
      );
}

class _Heading extends StatelessWidget {
  const _Heading(this.first, this.accent);
  final String first;
  final String accent;
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(first, style: PbText.title),
          Text(accent, style: PbText.title.copyWith(color: PbColors.rose)),
        ],
      );
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(message, style: PbText.caption.copyWith(color: PbColors.roseDeep)),
      );
}

class _SentCard extends StatelessWidget {
  const _SentCard({required this.title, required this.body, required this.buttonLabel, required this.onPressed});
  final String title;
  final String body;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 56),
          Center(
            child: Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: PbColors.roseTint),
              child: const Icon(Icons.mail_outline, size: 36, color: PbColors.rose),
            ),
          ),
          const SizedBox(height: 32),
          _Heading(title, 'Bunda'),
          const SizedBox(height: 12),
          Text(body, style: PbText.bodySecondary),
          const SizedBox(height: 32),
          PbPrimaryButton(label: buttonLabel, onPressed: onPressed),
        ],
      ),
    );
  }
}

/// 01 - Pilih Peran
class RoleScreen extends StatelessWidget {
  const RoleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      showBack: false,
      child: Padding(
        padding: const EdgeInsets.only(top: 88),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Logo(size: 64),
            const SizedBox(height: 28),
            const _Heading('Selamat datang di', 'Pulih Bunda'),
            const SizedBox(height: 16),
            const Text(
              'Pendamping ibu pasca melahirkan, dan suami sebagai pendamping. Pilih peran untuk melanjutkan.',
              style: PbText.bodySecondary,
            ),
            const SizedBox(height: 40),
            const Text('Saya adalah', style: PbText.bodyBold),
            const SizedBox(height: 12),
            PbPrimaryButton(
              label: 'Ibu',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LoginScreen(role: UserRole.ibu)),
              ),
            ),
            const SizedBox(height: 16),
            PbSecondaryButton(
              label: 'Suami',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LoginScreen(role: UserRole.suami)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip(this.role);
  final UserRole role;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(color: PbColors.roseTint, borderRadius: BorderRadius.circular(999)),
        child: Text(
          'Masuk sebagai ${role == UserRole.ibu ? 'Ibu' : 'Suami'}',
          style: PbText.chip.copyWith(color: PbColors.roseDeep),
        ),
      );
}

/// 01a - Masuk
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.role});
  final UserRole role;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _hide = true;
  bool _submitted = false;
  bool _busy = false;
  String? _authError;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  String? get _emailError {
    if (!_submitted) return null;
    final v = _email.text.trim();
    if (v.isEmpty) return 'Email wajib diisi';
    if (!_emailRe.hasMatch(v)) return 'Format email belum benar';
    return null;
  }

  String? get _passError {
    if (!_submitted) return null;
    if (_pass.text.length < 8) return 'Kata sandi minimal 8 karakter';
    return null;
  }

  Future<void> _submit() async {
    setState(() {
      _submitted = true;
      _authError = null;
    });
    if (_emailError != null || _passError != null || _busy) return;
    setState(() => _busy = true);
    final err = await context.read<AuthProvider>().login(
          role: widget.role,
          email: _email.text.trim(),
          password: _pass.text,
        );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _authError = err;
    });
    if (err == null) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      bottom: Center(
        child: TextButton(
          onPressed: _busy
              ? null
              : () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => RegisterScreen(role: widget.role)),
                  ),
          child: const Text('Belum punya akun? Daftar', style: TextStyle(color: PbColors.rose, fontWeight: FontWeight.w700)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          const _Logo(),
          const SizedBox(height: 20),
          const _Heading('Selamat datang', 'kembali'),
          const SizedBox(height: 12),
          _RoleChip(widget.role),
          const SizedBox(height: 24),
          PbTextField(
            label: 'Email',
            hint: 'nama@email.com',
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            errorText: _emailError,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          PbTextField(
            label: 'Kata sandi',
            hint: 'Minimal 8 karakter',
            controller: _pass,
            obscure: _hide,
            errorText: _passError,
            onChanged: (_) => setState(() {}),
            suffix: IconButton(
              tooltip: _hide ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
              icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
              onPressed: () => setState(() => _hide = !_hide),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _busy
                  ? null
                  : () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
                      ),
              child: const Text('Lupa kata sandi?', style: TextStyle(color: PbColors.rose)),
            ),
          ),
          const SizedBox(height: 8),
          if (_authError != null) _ErrorText(_authError!),
          PbPrimaryButton(label: 'Masuk', loading: _busy, onPressed: _submit),
        ],
      ),
    );
  }
}

/// 01b - Daftar
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.role});
  final UserRole role;
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _hide = true;
  bool _submitted = false;
  bool _busy = false;
  bool _emailSent = false;
  String? _authError;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  String? get _nameError => _submitted && _name.text.trim().isEmpty ? 'Nama wajib diisi' : null;
  String? get _emailError {
    if (!_submitted) return null;
    if (!_emailRe.hasMatch(_email.text.trim())) return 'Format email belum benar';
    return null;
  }

  String? get _passError => _submitted && _pass.text.length < 8 ? 'Kata sandi minimal 8 karakter' : null;

  Future<void> _submit() async {
    setState(() {
      _submitted = true;
      _authError = null;
    });
    if (_nameError != null || _emailError != null || _passError != null || _busy) return;
    setState(() => _busy = true);
    final res = await context.read<AuthProvider>().register(
          name: _name.text.trim(),
          email: _email.text.trim(),
          password: _pass.text,
          role: widget.role,
        );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _authError = res.error;
      _emailSent = res.ok && res.needsEmailConfirmation;
    });
    if (res.ok && !res.needsEmailConfirmation) {
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_emailSent) {
      return _SentCard(
        title: 'Cek email',
        body: 'Kami mengirim tautan verifikasi ke ${_email.text.trim()}. '
            'Buka tautan tersebut, lalu kembali dan masuk dengan email dan kata sandi Bunda.',
        buttonLabel: 'Kembali ke halaman masuk',
        onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
      );
    }
    return _AuthScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          const _Logo(size: 48),
          const SizedBox(height: 20),
          const _Heading('Buat akun', 'Pulih Bunda'),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(color: PbColors.roseTint, borderRadius: BorderRadius.circular(999)),
            child: Text(
              'Daftar sebagai ${widget.role == UserRole.ibu ? 'Ibu' : 'Suami'}',
              style: PbText.chip.copyWith(color: PbColors.roseDeep),
            ),
          ),
          const SizedBox(height: 24),
          PbTextField(label: 'Nama lengkap', hint: 'Nama Anda', controller: _name, errorText: _nameError, onChanged: (_) => setState(() {})),
          const SizedBox(height: 16),
          PbTextField(
            label: 'Email',
            hint: 'nama@email.com',
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            errorText: _emailError,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          PbTextField(
            label: 'Kata sandi',
            hint: 'Minimal 8 karakter',
            controller: _pass,
            obscure: _hide,
            errorText: _passError,
            onChanged: (_) => setState(() {}),
            suffix: IconButton(
              tooltip: _hide ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
              icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
              onPressed: () => setState(() => _hide = !_hide),
            ),
          ),
          const SizedBox(height: 24),
          if (_authError != null) _ErrorText(_authError!),
          PbPrimaryButton(label: 'Daftar', loading: _busy, onPressed: _submit),
        ],
      ),
    );
  }
}

/// 01c - Profil Bayi (onboarding ibu setelah email terverifikasi & masuk)
class BabyProfileScreen extends StatefulWidget {
  const BabyProfileScreen({super.key});
  @override
  State<BabyProfileScreen> createState() => _BabyProfileScreenState();
}

class _BabyProfileScreenState extends State<BabyProfileScreen> {
  final _baby = TextEditingController();
  final _birthCtl = TextEditingController();
  DateTime? _birth;
  String? _gender;
  bool _submitted = false;
  bool _busy = false;

  @override
  void dispose() {
    _baby.dispose();
    _birthCtl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _birth ?? now,
      firstDate: DateTime(now.year - 3),
      lastDate: now,
    );
    if (d != null) {
      setState(() {
        _birth = d;
        _birthCtl.text = fmtDate(d);
      });
    }
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (_baby.text.trim().isEmpty || _birth == null || _gender == null || _busy) return;
    final auth = context.read<AuthProvider>();
    final imun = context.read<ImmunizationProvider>();
    setState(() => _busy = true);
    await auth.saveChild(name: _baby.text.trim(), birth: _birth!, gender: _gender!);
    final childId = auth.childId;
    if (childId != null) await imun.ensureSetup(childId, auth.babyBirth);
    if (!mounted) return;
    setState(() => _busy = false);
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      showBack: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          const _Heading('Kenalan dengan', 'si kecil'),
          const SizedBox(height: 12),
          const Text('Tanggal lahir dipakai untuk menghitung jadwal imunisasi.', style: PbText.bodySecondary),
          const SizedBox(height: 24),
          PbTextField(
            label: 'Nama anak',
            hint: 'Nama si kecil',
            controller: _baby,
            errorText: _submitted && _baby.text.trim().isEmpty ? 'Nama anak wajib diisi' : null,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          PbTextField(
            label: 'Tanggal lahir',
            hint: 'Pilih tanggal',
            controller: _birthCtl,
            readOnly: true,
            onTap: _pickDate,
            errorText: _submitted && _birth == null ? 'Tanggal lahir wajib diisi' : null,
            suffix: const Icon(Icons.calendar_today_outlined, size: 20),
          ),
          const SizedBox(height: 16),
          const Text('Jenis kelamin', style: PbText.bodyBold),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final g in const ['laki-laki', 'perempuan']) ...[
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: _gender == g,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: () => setState(() => _gender = g),
                      child: Container(
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _gender == g ? PbColors.roseTint : Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: _gender == g ? PbColors.rose : PbColors.border),
                        ),
                        child: Text(
                          g == 'laki-laki' ? 'Laki-laki' : 'Perempuan',
                          style: PbText.bodyBold.copyWith(color: _gender == g ? PbColors.roseDeep : PbColors.ink),
                        ),
                      ),
                    ),
                  ),
                ),
                if (g == 'laki-laki') const SizedBox(width: 12),
              ],
            ],
          ),
          if (_submitted && _gender == null)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text('Pilih jenis kelamin', style: PbText.caption.copyWith(color: PbColors.roseDeep)),
            ),
          const SizedBox(height: 32),
          PbPrimaryButton(label: 'Simpan dan mulai', loading: _busy, onPressed: _save),
        ],
      ),
    );
  }
}

/// 01e - Buat kata sandi baru setelah membuka tautan reset dari email.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});
  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (_pass.text.length < 8) {
      setState(() => _error = 'Kata sandi minimal 8 karakter');
      return;
    }
    if (_pass.text != _confirm.text) {
      setState(() => _error = 'Konfirmasi kata sandi belum sama');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await context.read<AuthProvider>().completePasswordRecovery(_pass.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      showBack: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          const _Logo(),
          const SizedBox(height: 20),
          const _Heading('Buat kata sandi', 'baru'),
          const SizedBox(height: 12),
          const Text('Masukkan kata sandi baru untuk akun PulihBunda Anda.', style: PbText.bodySecondary),
          const SizedBox(height: 24),
          PbTextField(
            label: 'Kata sandi baru',
            hint: 'Minimal 8 karakter',
            controller: _pass,
            obscure: _hide,
            onChanged: (_) => setState(() {}),
            suffix: IconButton(
              tooltip: _hide ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
              icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
              onPressed: () => setState(() => _hide = !_hide),
            ),
          ),
          const SizedBox(height: 16),
          PbTextField(
            label: 'Ulangi kata sandi baru',
            hint: 'Ketik ulang kata sandi',
            controller: _confirm,
            obscure: _hide,
            errorText: _error,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 24),
          PbPrimaryButton(label: 'Simpan dan masuk', loading: _busy, onPressed: _submit),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: _busy ? null : () => context.read<AuthProvider>().cancelPasswordRecovery(),
              child: const Text('Batal', style: TextStyle(color: PbColors.rose)),
            ),
          ),
        ],
      ),
    );
  }
}

/// 01d + 01e - Lupa kata sandi dan Cek email
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  bool _sent = false;
  bool _submitted = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (!_emailRe.hasMatch(_email.text.trim()) || _busy) return;
    setState(() => _busy = true);
    final err = await context.read<AuthProvider>().sendPasswordReset(_email.text.trim());
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
      _sent = err == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_sent) {
      return _SentCard(
        title: 'Cek email',
        body: 'Kami mengirim petunjuk reset kata sandi ke ${_email.text.trim()}. '
            'Buka tautan di email tersebut untuk membuat kata sandi baru.',
        buttonLabel: 'Kembali masuk',
        onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
      );
    }
    final formatErr = _submitted && !_emailRe.hasMatch(_email.text.trim()) ? 'Format email belum benar' : null;
    return _AuthScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          const _Logo(),
          const SizedBox(height: 20),
          const _Heading('Lupa', 'kata sandi?'),
          const SizedBox(height: 12),
          const Text('Masukkan email akun Anda. Kami akan mengirim petunjuk untuk membuat kata sandi baru.', style: PbText.bodySecondary),
          const SizedBox(height: 24),
          PbTextField(
            label: 'Email',
            hint: 'nama@email.com',
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            errorText: formatErr,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 20),
          if (_error != null) _ErrorText(_error!),
          PbPrimaryButton(label: 'Kirim petunjuk', loading: _busy, onPressed: _submit),
        ],
      ),
    );
  }
}
