import 'package:flutter/foundation.dart';

enum UserRole { ibu, suami }

/// Autentikasi LOKAL (mock) untuk prototype.
/// TODO(api): ganti dengan POST /api/auth/login dan /register; simpan token
/// di flutter_secure_storage; tambahkan kunci aplikasi PIN/sidik jari (local_auth).
class AuthProvider extends ChangeNotifier {
  static const demoPassword = 'pulihbunda123';
  final Map<String, ({String name, String email, String password})> _accounts = {
    'admin@pulihbunda.id': (name: 'Admin', email: 'admin@pulihbunda.id', password: demoPassword),
    'user@pulihbunda.id': (name: 'User', email: 'user@pulihbunda.id', password: demoPassword),
  };

  bool loggedIn = false;
  UserRole role = UserRole.ibu;
  String name = '';
  String email = '';

  String childId = 'child-1';
  String babyName = 'Si Kecil';
  DateTime babyBirth = DateTime.now().subtract(const Duration(days: 12));
  String babyGender = 'perempuan';

  String get initial => name.isEmpty ? (role == UserRole.ibu ? 'B' : 'A') : name[0].toUpperCase();
  String get roleLabel => role == UserRole.ibu ? 'Ibu' : 'Suami';

  /// Mengembalikan pesan galat, atau null bila berhasil masuk.
  String? login({required UserRole role, required String email, required String password}) {
    final acc = _accounts[email.trim().toLowerCase()];
    if (acc == null || acc.password != password) return 'Email atau kata sandi salah';
    signIn(role: role, email: acc.email, name: acc.name);
    return null;
  }

  /// Mengembalikan pesan galat, atau null bila akun berhasil didaftarkan.
  String? registerAccount({required String name, required String email, required String password}) {
    final id = email.trim().toLowerCase();
    if (_accounts.containsKey(id)) return 'Email sudah terdaftar';
    _accounts[id] = (name: name.trim(), email: id, password: password);
    return null;
  }

  void signIn({required UserRole role, required String email, String? name}) {
    this.role = role;
    this.email = email;
    this.name = (name != null && name.trim().isNotEmpty) ? name.trim() : email.split('@').first;
    loggedIn = true;
    notifyListeners();
  }

  void setBaby({required String name, required DateTime birth, required String gender}) {
    babyName = name;
    babyBirth = birth;
    babyGender = gender;
    notifyListeners();
  }

  void signOut() {
    loggedIn = false;
    notifyListeners();
  }
}
