import 'package:flutter/foundation.dart';

enum UserRole { ibu, suami }

/// Autentikasi LOKAL (mock) untuk prototype.
/// TODO(api): ganti dengan POST /api/auth/login dan /register; simpan token
/// di flutter_secure_storage; tambahkan kunci aplikasi PIN/sidik jari (local_auth).
class AuthProvider extends ChangeNotifier {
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
