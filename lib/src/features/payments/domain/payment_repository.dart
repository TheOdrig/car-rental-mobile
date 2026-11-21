import 'package:car_rental_mobile/src/features/payments/domain/payment.dart';

abstract interface class PaymentRepository {
  Future<PaymentIntent> createPaymentIntent(int rentalId);

  Future<PaymentSummary> getPayment(int rentalId);
}
