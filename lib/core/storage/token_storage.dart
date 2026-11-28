import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Tempat menyimpan token masuk. Token tidak boleh disimpan di penyimpanan
/// biasa (SharedPreferences atau file teks).
abstract interface class TokenStorage {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

/// Keystore (Android) dan Keychain (iOS) dengan cache memori agar tidak
/// memanggil platform channel / Keystore berulang kali di tiap request API.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([this._storage = const FlutterSecureStorage()]);

  static const _key = 'auth_token';

  final FlutterSecureStorage _storage;
  bool _hasCache = false;
  String? _cachedToken;
  Future<String?>? _inflightRead;

  @override
  Future<String?> read() {
    if (_hasCache) return Future<String?>.value(_cachedToken);
    return _inflightRead ??= _readFromDisk();
  }

  Future<String?> _readFromDisk() async {
    try {
      _cachedToken = await _storage.read(key: _key);
      _hasCache = true;
      return _cachedToken;
    } catch (_) {
      _hasCache = true;
      return _cachedToken;
    } finally {
      _inflightRead = null;
    }
  }

  @override
  Future<void> write(String token) async {
    _cachedToken = token;
    _hasCache = true;
    try {
      await _storage.write(key: _key, value: token);
    } catch (_) {
      // Gunakan fallback memori bila keystore perangkat bermasalah
    }
  }

  @override
  Future<void> clear() async {
    _cachedToken = null;
    _hasCache = true;
    try {
      await _storage.delete(key: _key);
    } catch (_) {
      // Abaikan bila gagal menghapus dari keystore
    }
  }
}

/// Hanya di memori: untuk mode data contoh dan tes.
class MemoryTokenStorage implements TokenStorage {
  MemoryTokenStorage([this._token]);

  String? _token;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String token) async => _token = token;

  @override
  Future<void> clear() async => _token = null;
}
