import 'dart:convert';
import 'dart:io';

import 'package:car_rental_mobile/src/features/damages/domain/damage_failure.dart';
import 'package:dio/dio.dart';

DamageFailure mapDamageException(
  DioException exception, {
  required bool afterSend,
}) {
  final inner = exception.error;
  if (inner is DamageFailure) return inner;
  return switch (exception.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.badCertificate ||
    DioExceptionType.cancel => const DamageNetworkFailure(),
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.transformTimeout ||
    DioExceptionType.connectionError =>
      afterSend ? const DamageUncertainFailure() : const DamageNetworkFailure(),
    DioExceptionType.unknown =>
      afterSend && inner is IOException
          ? const DamageUncertainFailure()
          : const DamageNetworkFailure(),
    DioExceptionType.badResponse when exception.response != null =>
      _mapResponse(exception.response!, afterSend: afterSend),
    DioExceptionType.badResponse => const DamageUnknownFailure(),
  };
}

DamageFailure _mapResponse(
  Response<dynamic> response, {
  required bool afterSend,
}) {
  final status = response.statusCode ?? 0;
  final body = _problemBody(response.data);
  final codeValue = body?['code'];
  final code = codeValue is String ? codeValue : null;
  final detailValue = body?['detail'];
  final detail = detailValue is String && detailValue.isNotEmpty
      ? detailValue
      : null;
  if (afterSend && _gatewayOrTimeout(status)) {
    return const DamageUncertainFailure();
  }
  if (status == 404) return const DamageNotFoundFailure();
  if (code == 'DAMAGE_DISPUTE_ERROR' && status == 400) {
    return DamageDisputeRejectedFailure(message: detail);
  }
  if (status == 400) return DamageValidationFailure(message: detail);
  return DamageUnknownFailure(statusCode: status, code: code, message: detail);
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

bool _gatewayOrTimeout(int status) {
  return status == 408 ||
      status == 502 ||
      status == 504 ||
      (status >= 520 && status <= 524);
}
