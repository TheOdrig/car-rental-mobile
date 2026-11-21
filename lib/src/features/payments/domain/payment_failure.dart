sealed class PaymentFailure implements Exception {
  const PaymentFailure();
}

final class PaymentWindowNotOpenFailure extends PaymentFailure {
  const PaymentWindowNotOpenFailure({this.opensOn});

  final DateTime? opensOn;
}

final class PaymentDeadlinePassedFailure extends PaymentFailure {
  const PaymentDeadlinePassedFailure();
}

final class PaymentNotConfirmedFailure extends PaymentFailure {
  const PaymentNotConfirmedFailure();
}

final class PaymentConflictFailure extends PaymentFailure {
  const PaymentConflictFailure();
}

final class PaymentNotFoundFailure extends PaymentFailure {
  const PaymentNotFoundFailure();
}

final class PaymentUnavailableFailure extends PaymentFailure {
  const PaymentUnavailableFailure();
}

final class PaymentRateLimitedFailure extends PaymentFailure {
  const PaymentRateLimitedFailure({this.retryAfterSeconds});

  final int? retryAfterSeconds;
}

final class PaymentConfigMissingFailure extends PaymentFailure {
  const PaymentConfigMissingFailure();
}

final class PaymentUncertainFailure extends PaymentFailure {
  const PaymentUncertainFailure();
}

final class PaymentUnknownFailure extends PaymentFailure {
  const PaymentUnknownFailure({this.statusCode, this.code});

  final int? statusCode;
  final String? code;
}
