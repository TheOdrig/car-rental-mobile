import 'dart:async';

import 'package:car_rental_mobile/src/features/payments/domain/payment_sheet_gateway.dart';

class FakePaymentSheetGateway implements PaymentSheetGateway {
  FakePaymentSheetGateway([this.outcome = const PaymentSheetCompleted()]);

  PaymentSheetOutcome outcome;
  Completer<PaymentSheetOutcome>? gate;
  final List<PaymentSheetRequest> requests = [];

  @override
  Future<PaymentSheetOutcome> present(PaymentSheetRequest request) {
    requests.add(request);
    final pending = gate;
    return pending == null ? Future.value(outcome) : pending.future;
  }
}
