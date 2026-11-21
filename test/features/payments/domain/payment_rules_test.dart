import 'package:car_rental_mobile/src/features/payments/domain/payment.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('D-04 only pk_test_ publishable keys are accepted', () {
    expect(isTestPublishableKey('pk_test_51Abc'), isTrue);
    for (final key in [
      null,
      '',
      'pk_test_',
      'pk_live_51Abc',
      'sk_test_51Abc',
    ]) {
      expect(isTestPublishableKey(key), isFalse, reason: '$key');
    }
  });

  test('D-23 AUTHORIZED and CAPTURED are secured, nothing else is', () {
    final secured = RentalPaymentStatus.values.where((s) => s.isSecured);
    expect(secured, [
      RentalPaymentStatus.authorized,
      RentalPaymentStatus.captured,
    ]);
  });

  test('D-25 PAY-07 the cancel outcome follows the payment status', () {
    const confirmed = RentalStatus.confirmed;
    expect(
      cancelOutcomeFor(confirmed, RentalPaymentStatus.authorized),
      CancelPaymentOutcome.authorized,
    );
    expect(
      cancelOutcomeFor(confirmed, RentalPaymentStatus.captured),
      CancelPaymentOutcome.captured,
    );
    for (final status in [
      null,
      RentalPaymentStatus.pending,
      RentalPaymentStatus.failed,
      RentalPaymentStatus.cancelled,
    ]) {
      expect(
        cancelOutcomeFor(confirmed, status),
        CancelPaymentOutcome.unpaid,
        reason: '$status',
      );
    }
    expect(
      cancelOutcomeFor(confirmed, RentalPaymentStatus.refunded),
      CancelPaymentOutcome.none,
    );
    expect(
      cancelOutcomeFor(RentalStatus.requested, RentalPaymentStatus.authorized),
      CancelPaymentOutcome.none,
    );
  });
}
