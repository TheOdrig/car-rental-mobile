import 'dart:convert';

import 'package:car_rental_mobile/src/features/payments/domain/payment_failure.dart';
import 'package:dio/dio.dart';

PaymentFailure mapPaymentException(
  DioException exception, {
  required bool uncertainOnTransport,
}) {
  final inner = exception.error;
  if (inner is PaymentFailure) return inner;
  final transport = uncertainOnTransport
      ? const PaymentUncertainFailure()
      : const PaymentUnavailableFailure();
  return switch (exception.type) {
    DioExceptionType.badResponse when exception.response != null =>
      _mapResponse(exception.response!, transport),
    DioExceptionType.badResponse => const PaymentUnknownFailure(),
    _ => transport,
  };
}

PaymentFailure _mapResponse(
  Response<dynamic> response,
  PaymentFailure transport,
) {
  final status = response.statusCode ?? 0;
  final body = _problemBody(response.data);
  final codeValue = body?['code'];
  final code = codeValue is String ? codeValue : null;
  if (status == 429) {
    return PaymentRateLimitedFailure(
      retryAfterSeconds:
          _retryFromDetails(body) ??
          int.tryParse(response.headers.value('retry-after') ?? ''),
    );
  }
  if (code == 'PAYMENT_WINDOW_NOT_OPEN') {
    return PaymentWindowNotOpenFailure(opensOn: _opensOn(body));
  }
  if (code == 'PAYMENT_DEADLINE_PASSED') {
    return const PaymentDeadlinePassedFailure();
  }
  if (status >= 500 || status == 408) return transport;
  return switch (status) {
    400 => const PaymentNotConfirmedFailure(),
    403 || 404 => const PaymentNotFoundFailure(),
    409 => const PaymentConflictFailure(),
    _ => PaymentUnknownFailure(statusCode: status, code: code),
  };
}

DateTime? _opensOn(Map<String, dynamic>? body) {
  final details = body?['details'];
  if (details is! Map<String, dynamic>) return null;
  final value = details['paymentOpensOn'];
  if (value is! String) return null;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (match == null) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final date = DateTime(year, month, day);
  if (date.year != year || date.month != month || date.day != day) return null;
  return date;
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
