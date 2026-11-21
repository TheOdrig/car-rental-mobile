import 'package:car_rental_mobile/src/features/payments/domain/payment.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_failure.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_repository.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';

class FakePaymentRepository implements PaymentRepository {
  Future<PaymentIntent> Function(int rentalId)? onIntent;
  Future<PaymentSummary> Function(int rentalId)? onPayment;

  int intentCalls = 0;
  int paymentCalls = 0;

  @override
  Future<PaymentIntent> createPaymentIntent(int rentalId) {
    intentCalls++;
    final handler = onIntent;
    if (handler == null) throw StateError('no intent handler');
    return handler(rentalId);
  }

  @override
  Future<PaymentSummary> getPayment(int rentalId) {
    paymentCalls++;
    final handler = onPayment;
    return handler == null
        ? Future.error(const PaymentNotFoundFailure())
        : handler(rentalId);
  }
}

PaymentIntent intentOf({
  int rentalId = 1041,
  RentalPaymentStatus status = RentalPaymentStatus.pending,
  String? key = 'pk_test_fixture',
  double amount = 356,
  String currency = 'USD',
}) {
  return PaymentIntent(
    paymentId: 501,
    rentalId: rentalId,
    clientSecret: 'pi_secret_fixture',
    publishableKey: key,
    status: status,
    amount: amount,
    currency: currency,
  );
}

PaymentSummary summaryOf(
  RentalPaymentStatus status, {
  int rentalId = 1041,
  double amount = 356,
  double? refunded,
  String? failureReason,
}) {
  return PaymentSummary(
    paymentId: 501,
    rentalId: rentalId,
    status: status,
    amount: amount,
    currency: 'USD',
    refundedAmount: refunded,
    failureReason: failureReason,
  );
}

Future<T> paymentFailure<T>(PaymentFailure failure) => Future.error(failure);
