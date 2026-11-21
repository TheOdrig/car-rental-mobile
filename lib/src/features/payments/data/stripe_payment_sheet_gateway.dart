import 'package:car_rental_mobile/src/features/payments/domain/payment.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_sheet_gateway.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_stripe/flutter_stripe.dart';

const _merchantDisplayName = 'Car Rental';

PaymentSheetOutcome mapStripeFailure(StripeException exception) {
  final error = exception.error;
  return switch (error.code) {
    FailureCode.Canceled => const PaymentSheetDismissed(),
    _ => PaymentSheetFailed(message: _message(error)),
  };
}

String? _message(LocalizedErrorMessage error) {
  final localized = error.localizedMessage?.trim();
  if (localized != null && localized.isNotEmpty) return localized;
  final generic = error.message?.trim();
  return generic == null || generic.isEmpty ? null : generic;
}

class StripePaymentSheetGateway implements PaymentSheetGateway {
  const StripePaymentSheetGateway();

  @override
  Future<PaymentSheetOutcome> present(PaymentSheetRequest request) async {
    if (!isTestPublishableKey(request.publishableKey)) {
      return const PaymentSheetFailed();
    }
    try {
      Stripe.publishableKey = request.publishableKey;
      await Stripe.instance.applySettings();
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: request.clientSecret,
          merchantDisplayName: _merchantDisplayName,
        ),
      );
      await Stripe.instance.presentPaymentSheet();
      return const PaymentSheetCompleted();
    } on StripeException catch (exception) {
      return mapStripeFailure(exception);
    } on PlatformException {
      return const PaymentSheetFailed(uncertain: true);
    }
  }
}
