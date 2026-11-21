import 'dart:async';

import 'package:car_rental_mobile/src/features/auth/data/auth_api.dart';
import 'package:car_rental_mobile/src/features/auth/data/profile_api.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_failure.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_grant.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_repository.dart';
import 'package:car_rental_mobile/src/features/auth/domain/registration_data.dart';
import 'package:car_rental_mobile/src/features/auth/domain/user_profile.dart';
import 'package:car_rental_mobile/src/network/session_tokens.dart';

class DefaultAuthRepository implements AuthRepository {
  DefaultAuthRepository({
    required this._authApi,
    required this._profileApi,
    required this._store,
  });

  final AuthApi _authApi;
  final ProfileApi _profileApi;
  final TokenStore _store;

  @override
  Future<UserProfile?> restore() async {
    if (await _store.read() == null) return null;
    try {
      return await _profileApi.fetch();
    } on InvalidCredentialsFailure {
      return null;
    }
  }

  @override
  Future<UserProfile> login({
    required String username,
    required String password,
  }) async {
    await _revokeStoredSession();
    final grant = await _authApi.login(username: username, password: password);
    return _establish(grant);
  }

  @override
  Future<UserProfile> register(RegistrationData data) async {
    await _revokeStoredSession();
    final grant = await _authApi.register(data);
    return _establish(grant);
  }

  @override
  Future<void> forgotPassword(String email) => _authApi.forgotPassword(email);

  @override
  Future<void> logout() async {
    final tokens = await _store.read();
    await _store.clear();
    if (tokens != null) unawaited(_revoke(tokens.refreshToken));
  }

  Future<void> _revokeStoredSession() async {
    final tokens = await _store.read();
    if (tokens != null) unawaited(_revoke(tokens.refreshToken));
  }

  Future<void> _revoke(String refreshToken) async {
    try {
      await _authApi.logout(refreshToken);
    } on Object {
      return;
    }
  }

  Future<UserProfile> _establish(AuthGrant grant) async {
    await _store.write(grant.tokens);
    try {
      return await _profileApi.fetch();
    } on AuthFailure {
      return UserProfile(username: grant.username);
    }
  }
}
