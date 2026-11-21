import 'package:car_rental_mobile/src/features/payments/data/payment_failure_mapper.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_failure.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_repository.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:dio/dio.dart';

class PaymentApi implements PaymentRepository {
  PaymentApi({required this._dio});

  final Dio _dio;

  @override
  Future<PaymentIntent> createPaymentIntent(int rentalId) async {
    final data = await _send(
      () => _dio.post<Object?>('/api/v1/rentals/$rentalId/payment-intent'),
      uncertainOnTransport: false,
    );
    return _parseIntent(data);
  }

  @override
  Future<PaymentSummary> getPayment(int rentalId) async {
    final data = await _send(
      () => _dio.get<Object?>('/api/v1/rentals/$rentalId/payment'),
      uncertainOnTransport: true,
    );
    return _parseSummary(data);
  }

  Future<Object?> _send(
    Future<Response<Object?>> Function() call, {
    required bool uncertainOnTransport,
  }) async {
    try {
      return (await call()).data;
    } on DioException catch (error) {
      throw mapPaymentException(
        error,
        uncertainOnTransport: uncertainOnTransport,
      );
    }
  }
}

PaymentIntent _parseIntent(Object? value) {
  final map = _map(value);
  final status = RentalPaymentStatus.fromApi(_string(map['status']));
  final secret = _string(map['clientSecret']);
  final paymentId = map['paymentId'];
  final rentalId = map['rentalId'];
  final amount = map['amount'];
  final currency = _string(map['currency']);
  if (status == null ||
      secret == null ||
      paymentId is! num ||
      rentalId is! num ||
      amount is! num ||
      currency == null) {
    throw const PaymentUncertainFailure();
  }
  return PaymentIntent(
    paymentId: paymentId.toInt(),
    rentalId: rentalId.toInt(),
    clientSecret: secret,
    publishableKey: _string(map['publishableKey']),
    status: status,
    amount: amount.toDouble(),
    currency: currency,
  );
}

PaymentSummary _parseSummary(Object? value) {
  final map = _map(value);
  final status = RentalPaymentStatus.fromApi(_string(map['status']));
  final paymentId = map['paymentId'];
  final rentalId = map['rentalId'];
  final amount = map['amount'];
  final currency = _string(map['currency']);
  if (status == null ||
      paymentId is! num ||
      rentalId is! num ||
      amount is! num ||
      currency == null) {
    throw const PaymentUncertainFailure();
  }
  final refunded = map['refundedAmount'];
  return PaymentSummary(
    paymentId: paymentId.toInt(),
    rentalId: rentalId.toInt(),
    status: status,
    amount: amount.toDouble(),
    currency: currency,
    refundedAmount: refunded is num ? refunded.toDouble() : null,
    failureReason: _string(map['failureReason']),
  );
}

Map<String, dynamic> _map(Object? value) {
  if (value is Map<String, dynamic>) return value;
  throw const PaymentUncertainFailure();
}

String? _string(Object? value) {
  return value is String && value.isNotEmpty ? value : null;
}
