import 'dart:convert';

import 'package:car_rental_mobile/src/features/profile/domain/profile_failure.dart';
import 'package:dio/dio.dart';

const _incorrectCurrent = 'current password is incorrect';

ProfileFailure mapProfileException(DioException exception) {
  final inner = exception.error;
  if (inner is ProfileFailure) return inner;
  return switch (exception.type) {
    DioExceptionType.badResponse when exception.response != null =>
      _mapResponse(exception.response!),
    DioExceptionType.badResponse => const ProfileUnknownFailure(),
    _ => const ProfileNetworkFailure(),
  };
}

ProfileFailure _mapResponse(Response<dynamic> response) {
  final status = response.statusCode ?? 0;
  final body = _problemBody(response.data);
  final codeValue = body?['code'];
  final code = codeValue is String ? codeValue : null;
  final detailValue = body?['detail'];
  final detail = detailValue is String ? detailValue : null;
  if (code == 'INVALID_PASSWORD') {
    if (detail != null && detail.toLowerCase().contains(_incorrectCurrent)) {
      return const PasswordIncorrectFailure();
    }
    return PasswordRejectedFailure(message: detail);
  }
  if (code == 'FILE_UPLOAD_ERROR' ||
      code == 'INVALID_MULTIPART_REQUEST' ||
      code == 'PAYLOAD_TOO_LARGE') {
    return AvatarRejectedFailure(message: detail);
  }
  final fields = _fieldErrors(body);
  if (status == 400 && (fields.isNotEmpty || code == 'VALIDATION_FAILED')) {
    return ProfileValidationFailure(message: detail, fieldErrors: fields);
  }
  return ProfileUnknownFailure(statusCode: status, code: code, message: detail);
}

Map<String, String> _fieldErrors(Map<String, dynamic>? body) {
  final errors = body?['errors'];
  final out = <String, String>{};
  if (errors is List<dynamic>) {
    for (final item in errors) {
      if (item is Map<String, dynamic>) {
        final field = item['field'];
        final message = item['message'];
        if (field is String && message is String) {
          out.putIfAbsent(field, () => message);
        }
      }
    }
  }
  return out;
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
