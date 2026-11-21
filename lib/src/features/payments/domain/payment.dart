import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:meta/meta.dart';

@immutable
class PaymentIntent {
  const PaymentIntent({
    required this.paymentId,
    required this.rentalId,
    required this.clientSecret,
    required this.status,
    required this.amount,
    required this.currency,
    this.publishableKey,
  });

  final int paymentId;
  final int rentalId;
  final String clientSecret;
  final String? publishableKey;
  final RentalPaymentStatus status;
  final double amount;
  final String currency;

  bool get isSecured => status.isSecured;
}

@immutable
class PaymentSummary {
  const PaymentSummary({
    required this.paymentId,
    required this.rentalId,
    required this.status,
    required this.amount,
    required this.currency,
    this.refundedAmount,
    this.failureReason,
  });

  final int paymentId;
  final int rentalId;
  final RentalPaymentStatus status;
  final double amount;
  final String currency;
  final double? refundedAmount;
  final String? failureReason;
}

bool isTestPublishableKey(String? key) {
  return key != null && key.startsWith('pk_test_') && key.length > 8;
}
