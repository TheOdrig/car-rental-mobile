import 'package:meta/meta.dart';

@immutable
class PaymentSheetRequest {
  const PaymentSheetRequest({
    required this.publishableKey,
    required this.clientSecret,
  });

  final String publishableKey;
  final String clientSecret;
}

sealed class PaymentSheetOutcome {
  const PaymentSheetOutcome();
}

final class PaymentSheetCompleted extends PaymentSheetOutcome {
  const PaymentSheetCompleted();
}

final class PaymentSheetDismissed extends PaymentSheetOutcome {
  const PaymentSheetDismissed();
}

final class PaymentSheetFailed extends PaymentSheetOutcome {
  const PaymentSheetFailed({this.message, this.uncertain = false});

  final String? message;
  final bool uncertain;
}

abstract interface class PaymentSheetGateway {
  Future<PaymentSheetOutcome> present(PaymentSheetRequest request);
}
