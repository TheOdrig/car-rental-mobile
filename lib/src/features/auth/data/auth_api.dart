import 'package:car_rental_mobile/src/features/auth/data/auth_failure_mapper.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_failure.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_grant.dart';
import 'package:car_rental_mobile/src/features/auth/domain/registration_data.dart';
import 'package:car_rental_mobile/src/network/session_tokens.dart';
import 'package:dio/dio.dart';

class AuthApi implements TokenRefresher {
  AuthApi({required this._dio, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final Dio _dio;
  final DateTime Function() _now;

  Future<AuthGrant> login({
    required String username,
    required String password,
  }) {
    return _grant('/api/v1/auth/login', {
      'username': username,
      'password': password,
    });
  }

  Future<AuthGrant> register(RegistrationData data) {
    return _grant('/api/v1/auth/register', {
      'username': data.username,
      'email': data.email,
      'password': data.password,
      'firstName': ?data.firstName,
      'lastName': ?data.lastName,
    });
  }

  @override
  Future<SessionTokens> refresh(String refreshToken) async {
    try {
      final grant = await _grant('/api/v1/auth/refresh', {
        'refreshToken': refreshToken,
      });
      return grant.tokens;
    } on InvalidCredentialsFailure {
      throw const RefreshRejectedException();
    } on ValidationFailure {
      throw const RefreshRejectedException();
    }
  }

  Future<void> logout(String refreshToken) async {
    try {
      await _dio.post<void>(
        '/api/v1/auth/logout',
        data: {'refreshToken': refreshToken},
      );
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  Future<void> forgotPassword(String email) async {
    try {
      await _dio.post<void>(
        '/api/v1/auth/forgot-password',
        data: {'email': email},
      );
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  Future<AuthGrant> _grant(String path, Map<String, Object> body) async {
    final Response<dynamic> response;
    try {
      response = await _dio.post<dynamic>(path, data: body);
    } on DioException catch (error) {
      throw mapDioException(error);
    }
    final data = response.data;
    if (data is! Map<String, dynamic>) throw const UnknownFailure();
    final access = data['accessToken'];
    final refresh = data['refreshToken'];
    final expiresIn = data['expiresIn'];
    final username = data['username'];
    if (access is! String ||
        refresh is! String ||
        expiresIn is! num ||
        username is! String) {
      throw const UnknownFailure();
    }
    return AuthGrant(
      tokens: SessionTokens(
        accessToken: access,
        refreshToken: refresh,
        expiresAt: _now().add(Duration(seconds: expiresIn.toInt())),
      ),
      username: username,
    );
  }
}
