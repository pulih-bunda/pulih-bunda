import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../core/app_lock.dart';
import '../../core/db.dart';
import '../../core/format.dart';
import '../../core/notifications.dart';
import '../sync/sync_service.dart';

enum UserRole { ibu, suami }

class RegisterResult {
  const RegisterResult({this.error, this.needsEmailConfirmation = false});
  final String? error;
  final bool needsEmailConfirmation;
  bool get ok => error == null;
}

/// Autentikasi nyata lewat Supabase Auth + profil & data anak lokal (offline-first).
class AuthProvider extends ChangeNotifier {
  bool loggedIn = false;
  UserRole role = UserRole.ibu;
  String name = '';
  String email = '';
  String? userId;

  String? childId;
  String babyName = 'Si Kecil';
  DateTime babyBirth = DateTime.now();
  String babyGender = 'perempuan';
  bool reminderOn = true;
  /// True saat pengguna membuka tautan reset kata sandi dari email.
  bool recoveringPassword = false;
  static const authRedirectUri = 'pulihbunda://reset-password';
  bool _authInFlight = false;

  SupabaseClient get _client => Supabase.instance.client;

  String get initial => name.isEmpty ? (role == UserRole.ibu ? 'B' : 'A') : name[0].toUpperCase();
  String get roleLabel => role == UserRole.ibu ? 'Ibu' : 'Suami';

  /// Ibu yang sudah masuk tetapi belum mengisi profil bayi.
  bool get needsBabyProfile => loggedIn && role == UserRole.ibu && childId == null;

  static UserRole _roleFrom(String? v) => v == 'suami' ? UserRole.suami : UserRole.ibu;

  static String _fallbackName(String email) {
    final local = email.split('@').first.trim();
    return local.isEmpty ? 'Pengguna' : local;
  }

  /// Dipanggil sekali saat aplikasi mulai, setelah Supabase.initialize.
  Future<void> init() async {
    _client.auth.onAuthStateChange.listen((state) {
      if (state.event == AuthChangeEvent.passwordRecovery) {
        recoveringPassword = true;
        notifyListeners();
      } else if (state.event == AuthChangeEvent.signedIn && state.session != null) {
        // Tautan verifikasi email masuk lewat deep link dan langsung membuat sesi.
        unawaited(_handleExternalSignIn(state.session!.user));
      }
    });
    final user = _client.auth.currentUser;
    if (user == null) return;
    userId = user.id;
    email = user.email ?? '';
    final meta = user.userMetadata ?? {};
    final metaName = (meta['name'] as String?)?.trim() ?? '';
    name = metaName.isNotEmpty ? metaName : _fallbackName(email);
    role = _roleFrom(meta['role'] as String?);
    await _loadLocal();
    loggedIn = true;
    notifyListeners();
    // Sinkron di latar belakang agar data terbaru dari cloud masuk.
    _backgroundInitialSync();
  }

  Future<void> _backgroundInitialSync() async {
    final ok = await SyncService.instance.sync();
    final inserted = await _ensureLocalProfile();
    if (ok && inserted) await SyncService.instance.sync();
    await _loadLocal();
    notifyListeners();
  }

  Future<void> _loadLocal() async {
    final uid = userId;
    if (uid == null) return;
    final db = await AppDb.get();
    final prow = await db.query('profiles', where: 'id = ?', whereArgs: [uid], limit: 1);
    if (prow.isNotEmpty) {
      final r = prow.first;
      final n = (r['name'] as String?) ?? '';
      if (n.isNotEmpty) name = n;
      role = _roleFrom(r['role'] as String?);
      reminderOn = ((r['reminder_on'] as int?) ?? 1) == 1;
    }
    final crows = await db.query('children', orderBy: 'updated_at DESC', limit: 1);
    if (crows.isNotEmpty) {
      final c = crows.first;
      childId = c['id'] as String;
      babyName = (c['name'] as String?) ?? 'Si Kecil';
      babyBirth = DateTime.tryParse((c['birth_date'] as String?) ?? '') ?? DateTime.now();
      babyGender = (c['gender'] as String?) ?? 'perempuan';
    } else {
      childId = null;
      babyName = 'Si Kecil';
      babyGender = 'perempuan';
    }
  }

  /// Buat baris profil lokal bila belum ada. Mengembalikan true bila baru dibuat.
  Future<bool> _ensureLocalProfile() async {
    final uid = userId;
    if (uid == null) return false;
    final db = await AppDb.get();
    final rows = await db.query('profiles', where: 'id = ?', whereArgs: [uid], limit: 1);
    if (rows.isNotEmpty) return false;
    await db.insert('profiles', {
      'id': uid,
      'name': name,
      'role': role.name,
      'reminder_on': 1,
      'updated_at': isoNow(),
      'tersinkron': 0,
    });
    return true;
  }

  Future<void> _handleExternalSignIn(User user) async {
    if (loggedIn || _authInFlight) return;
    _authInFlight = true;
    try {
      await _establishSession(user);
    } catch (_) {
      // Biarkan pengguna masuk manual bila pemulihan sesi dari tautan gagal.
    } finally {
      _authInFlight = false;
    }
  }

  Future<String?> _establishSession(User user, {UserRole? chosenRole}) async {
    userId = user.id;
    email = user.email ?? '';
    final meta = user.userMetadata ?? {};
    final metaName = ((meta['name'] as String?) ?? '').trim();
    name = metaName.isNotEmpty ? metaName : _fallbackName(email);
    role = _roleFrom((meta['role'] as String?) ?? (chosenRole ?? role).name);

    final firstSyncOk = await SyncService.instance.sync();
    final inserted = await _ensureLocalProfile();
    if (firstSyncOk && inserted) {
      await SyncService.instance.sync();
    }
    await _loadLocal();
    loggedIn = true;
    recoveringPassword = false;
    notifyListeners();
    return null;
  }

  /// Masuk dengan email + kata sandi. Mengembalikan pesan galat atau null.
  Future<String?> login({
    required UserRole role,
    required String email,
    required String password,
  }) async {
    _authInFlight = true;
    try {
      final res = await _client.auth.signInWithPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final user = res.user;
      if (user == null) return 'Gagal masuk. Coba lagi.';
      final mismatch = roleMismatchError(
        storedRole: (user.userMetadata ?? {})['role'] as String?,
        chosenRole: role,
      );
      if (mismatch != null) {
        try {
          await _client.auth.signOut(scope: SignOutScope.local);
        } catch (_) {}
        return mismatch;
      }
      return await _establishSession(user, chosenRole: role);
    } catch (e) {
      return friendlyAuthError(e);
    } finally {
      _authInFlight = false;
    }
  }

  Future<RegisterResult> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    _authInFlight = true;
    try {
      final res = await _client.auth.signUp(
        email: email.trim().toLowerCase(),
        password: password,
        data: {'name': name.trim(), 'role': role.name},
        emailRedirectTo: authRedirectUri,
      );
      final user = res.user;
      if (user == null) return const RegisterResult(error: 'Pendaftaran gagal. Coba lagi.');
      if (user.identities != null && user.identities!.isEmpty) {
        return const RegisterResult(error: 'Email sudah terdaftar. Silakan masuk.');
      }
      if (res.session == null) {
        return const RegisterResult(needsEmailConfirmation: true);
      }
      final err = await _establishSession(user, chosenRole: role);
      return RegisterResult(error: err);
    } catch (e) {
      return RegisterResult(error: friendlyAuthError(e));
    } finally {
      _authInFlight = false;
    }
  }

  Future<String?> sendPasswordReset(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(
        email.trim().toLowerCase(),
        redirectTo: authRedirectUri,
      );
      return null;
    } catch (e) {
      return friendlyAuthError(e);
    }
  }

  /// Selesai dari tautan reset: simpan kata sandi baru lalu masuk ke aplikasi.
  Future<String?> completePasswordRecovery(String newPassword) async {
    _authInFlight = true;
    try {
      final res = await _client.auth.updateUser(UserAttributes(password: newPassword));
      recoveringPassword = false;
      final user = res.user ?? _client.auth.currentUser;
      if (user == null) return 'Sesi reset telah berakhir. Silakan masuk kembali.';
      return await _establishSession(user);
    } catch (e) {
      return friendlyAuthError(e);
    } finally {
      _authInFlight = false;
    }
  }

  Future<void> cancelPasswordRecovery() async {
    try {
      await _client.auth.signOut(scope: SignOutScope.local);
    } catch (_) {}
    recoveringPassword = false;
    notifyListeners();
  }

  Future<String?> changePassword(String newPassword) async {
    try {
      await _client.auth.updateUser(UserAttributes(password: newPassword));
      return null;
    } catch (e) {
      return friendlyAuthError(e);
    }
  }

  /// Ubah nama profil lalu sinkronkan.
  Future<void> updateName(String newName) async {
    final uid = userId;
    if (uid == null) return;
    name = newName.trim();
    final db = await AppDb.get();
    await db.update(
      'profiles',
      {'name': name, 'updated_at': isoNow(), 'tersinkron': 0},
      where: 'id = ?',
      whereArgs: [uid],
    );
    notifyListeners();
    await SyncService.instance.sync();
  }

  /// Simpan bayi (buat bila belum ada, ubah bila sudah) lalu sinkronkan.
  Future<void> saveChild({required String name, required DateTime birth, required String gender}) async {
    final db = await AppDb.get();
    final now = isoNow();
    final data = {
      'name': name.trim(),
      'birth_date': isoDate(birth),
      'gender': gender,
      'updated_at': now,
      'tersinkron': 0,
    };
    if (childId == null) {
      childId = const Uuid().v4();
      await db.insert('children', {'id': childId, ...data});
    } else {
      await db.update('children', data, where: 'id = ?', whereArgs: [childId]);
    }
    babyName = name.trim();
    babyBirth = dateOnly(birth);
    babyGender = gender;
    notifyListeners();
    await SyncService.instance.sync();
  }

  /// Sinkronkan manual lalu muat ulang profil & data bayi dari lokal.
  Future<bool> syncNow() async {
    final ok = await SyncService.instance.sync();
    await _loadLocal();
    notifyListeners();
    return ok;
  }

  Future<void> _wipeAndReset() async {
    SyncService.instance.reset();
    await AppLock.instance.clear();
    await AppNotifications.cancelAll();
    await AppDb.wipeUserData();
    loggedIn = false;
    userId = null;
    childId = null;
    name = '';
    email = '';
    babyName = 'Si Kecil';
    role = UserRole.ibu;
    reminderOn = true;
    recoveringPassword = false;
    notifyListeners();
  }

  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Sesi lokal tetap dibersihkan walau jaringan putus.
    }
    await _wipeAndReset();
  }

  /// Hapus akun di Supabase (fungsi SQL delete_my_account) lalu bersihkan perangkat.
  Future<String?> deleteAccount() async {
    try {
      await _client.rpc('delete_my_account');
    } catch (e) {
      if (e is PostgrestException) return friendlySyncError(e);
      return friendlyAuthError(e);
    }
    try {
      await _client.auth.signOut(scope: SignOutScope.local);
    } catch (_) {}
    await _wipeAndReset();
    return null;
  }
}

/// Galat bila peran yang dipilih saat masuk tidak sesuai peran akun.
String? roleMismatchError({required String? storedRole, required UserRole chosenRole}) {
  if (storedRole == null) return null;
  final stored = storedRole == 'suami' ? UserRole.suami : UserRole.ibu;
  if (stored == chosenRole) return null;
  final label = stored == UserRole.ibu ? 'Ibu' : 'Suami';
  return 'Akun ini terdaftar sebagai $label. Silakan masuk melalui pilihan $label.';
}

String friendlyAuthError(Object e) {
  if (e is PostgrestException) return friendlySyncError(e);
  final raw = e is AuthException ? e.message : e.toString();
  final low = raw.toLowerCase();
  if (e is AuthRetryableFetchException ||
      low.contains('socketexception') ||
      low.contains('failed host lookup') ||
      low.contains('clientexception') ||
      low.contains('connection')) {
    return 'Tidak ada koneksi internet';
  }
  if (low.contains('invalid login credentials')) return 'Email atau kata sandi salah';
  if (low.contains('email not confirmed')) {
    return 'Email belum dikonfirmasi. Buka tautan verifikasi di email Bunda.';
  }
  if (low.contains('already registered') || low.contains('already been registered')) {
    return 'Email sudah terdaftar. Silakan masuk.';
  }
  if (low.contains('password should be') || low.contains('weak password')) {
    return 'Kata sandi terlalu lemah (minimal 8 karakter).';
  }
  if (low.contains('rate limit') || low.contains('too many') || low.contains('security purposes')) {
    return 'Terlalu banyak percobaan. Coba lagi beberapa saat lagi.';
  }
  if (e is AuthException) {
    return raw.isNotEmpty ? raw : 'Terjadi kesalahan autentikasi.';
  }
  return 'Terjadi kesalahan. Periksa koneksi lalu coba lagi.';
}
