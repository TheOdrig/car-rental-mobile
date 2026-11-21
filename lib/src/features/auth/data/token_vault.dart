import 'dart:convert';

import 'package:car_rental_mobile/src/network/session_tokens.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenVault implements TokenStore {
  TokenVault({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const storageKey = 'car_rental.session.v1';

  final FlutterSecureStorage _storage;

  @override
  Future<SessionTokens?> read() async {
    final raw = await _storage.read(key: storageKey);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) throw const FormatException();
      final access = decoded['access'];
      final refresh = decoded['refresh'];
      final expires = decoded['expiresAt'];
      if (access is! String || refresh is! String || expires is! int) {
        throw const FormatException();
      }
      return SessionTokens(
        accessToken: access,
        refreshToken: refresh,
        expiresAt: DateTime.fromMillisecondsSinceEpoch(expires, isUtc: true),
      );
    } on FormatException {
      await _storage.delete(key: storageKey);
      return null;
    }
  }

  @override
  Future<void> write(SessionTokens tokens) {
    return _storage.write(
      key: storageKey,
      value: jsonEncode({
        'access': tokens.accessToken,
        'refresh': tokens.refreshToken,
        'expiresAt': tokens.expiresAt.toUtc().millisecondsSinceEpoch,
      }),
    );
  }

  @override
  Future<void> clear() => _storage.delete(key: storageKey);
}
