import 'dart:convert';

import 'package:car_rental_mobile/src/features/auth/domain/auth_failure.dart';
import 'package:car_rental_mobile/src/network/session_tokens.dart';
import 'package:dio/dio.dart';

AuthFailure mapDioException(DioException exception) {
  final inner = exception.error;
  if (inner is AuthFailure) return inner;
  if (inner is RefreshRejectedException ||
      inner is SessionSupersededException) {
    return const InvalidCredentialsFailure();
  }
  return switch (exception.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.transformTimeout ||
    DioExceptionType.connectionError => const NetworkFailure(),
    DioExceptionType.badResponse when exception.response != null => mapResponse(
      exception.response!,
    ),
    DioExceptionType.badResponse ||
    DioExceptionType.badCertificate ||
    DioExceptionType.cancel ||
    DioExceptionType.unknown => const UnknownFailure(),
  };
}

AuthFailure mapResponse(Response<dynamic> response) {
  final status = response.statusCode ?? 0;
  final body = _problemBody(response.data);
  final code = body?['code'];
  final codeText = code is String ? code : null;
  switch (status) {
    case 429:
      return RateLimitedFailure(
        retryAfterSeconds:
            _retryFromDetails(body) ??
            int.tryParse(response.headers.value('retry-after') ?? ''),
      );
    case 401:
      return const InvalidCredentialsFailure();
    case 409 when codeText == 'USER_ALREADY_EXISTS':
      return const UserAlreadyExistsFailure();
    case 400:
      return ValidationFailure(_fieldErrors(body));
  }
  return UnknownFailure(statusCode: status, code: codeText);
}

Map<String, dynamic>? _problemBody(Object? data) {
  if (data is Map<String, dynamic>) return data;
  if (data is String && data.isNotEmpty) {
    try {
      final decoded = jsonDecode(data);
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      return null;
    }
  }
  return null;
}

int? _retryFromDetails(Map<String, dynamic>? body) {
  final details = body?['details'];
  if (details is Map<String, dynamic>) {
    final value = details['retryAfterSeconds'];
    if (value is num) return value.toInt();
  }
  return null;
}

Map<String, String> _fieldErrors(Map<String, dynamic>? body) {
  final result = <String, String>{};
  final errors = body?['errors'];
  if (errors is List<dynamic>) {
    for (final entry in errors) {
      if (entry is Map<String, dynamic>) {
        final field = entry['field'];
        final message = entry['message'];
        if (field is String && message is String) {
          result.putIfAbsent(field, () => message);
        }
      }
    }
  }
  return result;
}
