import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const appStorage = FlutterSecureStorage();

/// Menyimpan sesi Supabase di secure storage (Android Keystore/Keychain).
class SecureLocalStorage extends LocalStorage {
  SecureLocalStorage({this.key = 'pb_supabase_session'});
  final String key;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() async => (await appStorage.read(key: key)) != null;

  @override
  Future<String?> accessToken() => appStorage.read(key: key);

  @override
  Future<void> removePersistedSession() => appStorage.delete(key: key);

  @override
  Future<void> persistSession(String persistSessionString) =>
      appStorage.write(key: key, value: persistSessionString);
}
