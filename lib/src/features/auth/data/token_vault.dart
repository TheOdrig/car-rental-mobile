import 'dart:convert';

import 'package:car_rental_mobile/src/network/session_tokens.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenVault implements TokenStore {
  TokenVault({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const storageKey = 'car_rental.session.v1';

  final FlutterSecureStorage _storage;
  int _epoch = 0;
  Future<void> _tail = Future<void>.value();

  @override
  int get epoch => _epoch;

  Future<T> _serial<T>(Future<T> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  @override
  Future<SessionTokens?> read() async {
    final String? raw;
    try {
      raw = await _storage.read(key: storageKey);
    } on PlatformException {
      await _storage.delete(key: storageKey);
      return null;
    }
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
    _epoch++;
    return _serial(() => _persist(tokens));
  }

  @override
  Future<bool> rotate(SessionTokens tokens, {required int expectedEpoch}) {
    return _serial(() async {
      if (_epoch != expectedEpoch) return false;
      await _persist(tokens);
      return true;
    });
  }

  @override
  Future<void> clear() {
    _epoch++;
    return _serial(() => _storage.delete(key: storageKey));
  }

  Future<void> _persist(SessionTokens tokens) {
    return _storage.write(
      key: storageKey,
      value: jsonEncode({
        'access': tokens.accessToken,
        'refresh': tokens.refreshToken,
        'expiresAt': tokens.expiresAt.toUtc().millisecondsSinceEpoch,
      }),
    );
  }
}
