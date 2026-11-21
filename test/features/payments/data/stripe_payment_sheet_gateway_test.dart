import 'package:car_rental_mobile/src/features/payments/data/stripe_payment_sheet_gateway.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_sheet_gateway.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:flutter_test/flutter_test.dart';

StripeException _exception(
  FailureCode code, {
  String? localized,
  String? message,
}) {
  return StripeException(
    error: LocalizedErrorMessage(
      code: code,
      localizedMessage: localized,
      message: message,
    ),
  );
}

void main() {
  group('mapStripeFailure (PAY-02)', () {
    test('Canceled is a dismissed sheet', () {
      expect(
        mapStripeFailure(_exception(FailureCode.Canceled)),
        isA<PaymentSheetDismissed>(),
      );
    });

    test('Failed carries the localized message', () {
      final outcome = mapStripeFailure(
        _exception(FailureCode.Failed, localized: 'Your card was declined.'),
      );

      expect(
        outcome,
        isA<PaymentSheetFailed>().having(
          (o) => o.message,
          'message',
          'Your card was declined.',
        ),
      );
    });

    test('Failed falls back to the generic message, then to none', () {
      expect(
        mapStripeFailure(_exception(FailureCode.Failed, message: ' Boom ')),
        isA<PaymentSheetFailed>().having((o) => o.message, 'message', 'Boom'),
      );
      expect(
        mapStripeFailure(_exception(FailureCode.Timeout, localized: '  ')),
        isA<PaymentSheetFailed>().having((o) => o.message, 'message', isNull),
      );
      expect(
        mapStripeFailure(_exception(FailureCode.Unknown)),
        isA<PaymentSheetFailed>(),
      );
    });
  });

  test(
    'PAY-02 D-04 a key that is not pk_test_ never reaches the sheet',
    () async {
      for (final key in ['pk_live_abc', '', 'pk_test_']) {
        final outcome = await const StripePaymentSheetGateway().present(
          PaymentSheetRequest(publishableKey: key, clientSecret: 'secret'),
        );

        expect(outcome, isA<PaymentSheetFailed>(), reason: key);
      }
    },
  );
}
