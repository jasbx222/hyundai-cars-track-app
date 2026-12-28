import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class Tokens {
  const Tokens({required this.access, required this.refresh});

  final String access;
  final String refresh;
}

/// Keeps the tokens in the Android Keystore or the iOS Keychain. The password is never kept.
abstract interface class SessionStore {
  Future<Tokens?> read();
  Future<void> write(Tokens tokens);
  Future<void> clear();
  Future<String?> readAccountType();
  Future<void> writeAccountType(String type);
}

class SecureSessionStore implements SessionStore {
  const SecureSessionStore([this._storage = const FlutterSecureStorage()]);

  static const _access = 'access_token', _refresh = 'refresh_token', _type = 'account_type';
  final FlutterSecureStorage _storage;

  @override
  Future<Tokens?> read() async {
    final (access, refresh) = (await _storage.read(key: _access), await _storage.read(key: _refresh));
    return access == null || refresh == null ? null : Tokens(access: access, refresh: refresh);
  }

  @override
  Future<void> write(Tokens tokens) async {
    // The refresh token works once, so it goes first: losing the access token only costs one more refresh.
    await _storage.write(key: _refresh, value: tokens.refresh);
    await _storage.write(key: _access, value: tokens.access);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _access);
    await _storage.delete(key: _refresh);
  }

  @override
  Future<String?> readAccountType() => _storage.read(key: _type);

  @override
  Future<void> writeAccountType(String type) => _storage.write(key: _type, value: type);
}
