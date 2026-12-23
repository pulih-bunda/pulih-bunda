import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// Kunci aplikasi PIN (hash+salt di secure storage) dengan opsi biometrik.
class AppLock extends ChangeNotifier {
  AppLock._();
  static final AppLock instance = AppLock._();

  static const _pinSaltKey = 'pb_pin_salt';
  static const _pinHashKey = 'pb_pin_hash';
  static const _bioKey = 'pb_biometric_enabled';

  static const _storage = FlutterSecureStorage();
  final _auth = LocalAuthentication();

  bool hasPin = false;
  bool biometricEnabled = false;
  bool locked = false;

  Future<void> load() async {
    final salt = await _storage.read(key: _pinSaltKey);
    final hash = await _storage.read(key: _pinHashKey);
    hasPin = salt != null && hash != null && salt.isNotEmpty && hash.isNotEmpty;
    biometricEnabled = (await _storage.read(key: _bioKey)) == '1';
    locked = hasPin;
    notifyListeners();
  }

  void lock() {
    if (!hasPin || locked) return;
    locked = true;
    notifyListeners();
  }

  Future<void> setPin(String pin) async {
    final salt = _randomSalt();
    final hash = _hash(pin, salt);
    await _storage.write(key: _pinSaltKey, value: salt);
    await _storage.write(key: _pinHashKey, value: hash);
    hasPin = true;
    locked = false;
    notifyListeners();
  }

  Future<bool> verifyPin(String pin) async {
    if (!hasPin) return true;
    final salt = await _storage.read(key: _pinSaltKey);
    final hash = await _storage.read(key: _pinHashKey);
    if (salt == null || hash == null) return false;
    final ok = _hash(pin, salt) == hash;
    if (ok) {
      locked = false;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> canUseBiometric() async {
    try {
      return await _auth.isDeviceSupported() && await _auth.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await _storage.write(key: _bioKey, value: enabled ? '1' : '0');
    biometricEnabled = enabled;
    notifyListeners();
  }

  Future<bool> authenticateBiometric() async {
    try {
      return await _auth.authenticate(
        localizedReason: 'Verifikasi biometrik PulihBunda',
        biometricOnly: true,
      );
    } catch (_) {
      return false;
    }
  }

  Future<bool> unlockWithBiometric() async {
    if (!biometricEnabled) return false;
    final ok = await authenticateBiometric();
    if (ok) {
      locked = false;
      notifyListeners();
    }
    return ok;
  }

  Future<void> removePin() async {
    await _storage.delete(key: _pinSaltKey);
    await _storage.delete(key: _pinHashKey);
    await _storage.delete(key: _bioKey);
    hasPin = false;
    biometricEnabled = false;
    locked = false;
    notifyListeners();
  }

  /// Dipanggil saat logout / hapus akun agar PIN pengguna sebelumnya tidak tertinggal.
  Future<void> clear() => removePin();

  static String _randomSalt() {
    final rnd = Random.secure();
    final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static String _hash(String pin, String salt) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();
}
