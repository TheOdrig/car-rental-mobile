import 'dart:convert';
import 'dart:io';

import 'package:car_rental_mobile/src/features/rentals/domain/rental_failure.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:dio/dio.dart';

RentalFailure mapRentalException(
  DioException exception, {
  required bool afterSend,
}) {
  final inner = exception.error;
  if (inner is RentalFailure) return inner;
  return switch (exception.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.badCertificate ||
    DioExceptionType.cancel => const RentalNetworkFailure(),
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.transformTimeout ||
    DioExceptionType.connectionError =>
      afterSend ? const RentalUncertainFailure() : const RentalNetworkFailure(),
    DioExceptionType.unknown =>
      afterSend && inner is IOException
          ? const RentalUncertainFailure()
          : const RentalNetworkFailure(),
    DioExceptionType.badResponse when exception.response != null =>
      _mapResponse(exception.response!, afterSend: afterSend),
    DioExceptionType.badResponse => const RentalUnknownFailure(),
  };
}

RentalFailure _mapResponse(
  Response<dynamic> response, {
  required bool afterSend,
}) {
  final status = response.statusCode ?? 0;
  final body = _problemBody(response.data);
  final codeValue = body?['code'];
  final code = codeValue is String ? codeValue : null;
  final detailValue = body?['detail'];
  final detail = detailValue is String ? detailValue : '';
  if (status == 429) {
    return RentalRateLimitedFailure(
      retryAfterSeconds:
          _retryFromDetails(body) ??
          int.tryParse(response.headers.value('retry-after') ?? ''),
    );
  }
  if (afterSend && _gatewayOrTimeout(status)) {
    return const RentalUncertainFailure();
  }
  if (status == 404) return const RentalNotFoundFailure();
  if (status == 402 || code == 'PAYMENT_FAILED') {
    return const RentalPaymentFailedFailure();
  }
  switch (code) {
    case 'CAR_DATES_UNAVAILABLE':
      return const RentalDatesUnavailableFailure();
    case 'CAR_NOT_AVAILABLE':
      return RentalCarUnavailableFailure(carStatus: _carStatus(detail));
    case 'OPEN_RENTAL_REQUEST_LIMIT_EXCEEDED':
      return RentalOpenLimitFailure(
        limit: _firstNumber(detail) ?? maxOpenRequests,
      );
    case 'RENTAL_CANCEL_NOT_ALLOWED':
    case 'INVALID_RENTAL_STATE':
      return const RentalCancelNotAllowedFailure();
    case 'RENTAL_VALIDATION_FAILED':
      return _validation(detail);
  }
  if (status == 400) return const RentalValidationFailure();
  return RentalUnknownFailure(statusCode: status, code: code);
}

RentalFailure _validation(String detail) {
  final text = detail.toLowerCase();
  if (text.contains('in the past')) return const RentalStartInPastFailure();
  if (text.contains('after start date')) {
    return const RentalEndBeforeStartFailure();
  }
  if (text.contains('days ahead')) {
    return RentalTooFarAheadFailure(days: _firstNumber(detail) ?? maxLeadDays);
  }
  if (text.contains('longer than')) {
    return RentalTooLongFailure(days: _firstNumber(detail) ?? maxRentalDays);
  }
  return const RentalValidationFailure();
}

String? _carStatus(String detail) {
  final match = RegExp(r'status is:\s*([A-Za-z ]+)').firstMatch(detail);
  final value = match?.group(1)?.trim();
  return value == null || value.isEmpty ? null : value.toLowerCase();
}

int? _firstNumber(String text) {
  final match = RegExp(r'\d+').firstMatch(text);
  return match == null ? null : int.tryParse(match.group(0)!);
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

bool _gatewayOrTimeout(int status) {
  return status == 408 ||
      status == 502 ||
      status == 504 ||
      (status >= 520 && status <= 524);
}
