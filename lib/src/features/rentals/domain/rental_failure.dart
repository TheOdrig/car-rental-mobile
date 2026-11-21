sealed class RentalFailure implements Exception {
  const RentalFailure();
}

final class RentalNetworkFailure extends RentalFailure {
  const RentalNetworkFailure();
}

final class RentalUncertainFailure extends RentalFailure {
  const RentalUncertainFailure();
}

final class RentalNotFoundFailure extends RentalFailure {
  const RentalNotFoundFailure();
}

final class RentalDatesUnavailableFailure extends RentalFailure {
  const RentalDatesUnavailableFailure();
}

final class RentalCarUnavailableFailure extends RentalFailure {
  const RentalCarUnavailableFailure({this.carStatus});

  final String? carStatus;
}

final class RentalOpenLimitFailure extends RentalFailure {
  const RentalOpenLimitFailure({required this.limit});

  final int limit;
}

final class RentalTooLongFailure extends RentalFailure {
  const RentalTooLongFailure({required this.days});

  final int days;
}

final class RentalTooFarAheadFailure extends RentalFailure {
  const RentalTooFarAheadFailure({required this.days});

  final int days;
}

final class RentalStartInPastFailure extends RentalFailure {
  const RentalStartInPastFailure();
}

final class RentalEndBeforeStartFailure extends RentalFailure {
  const RentalEndBeforeStartFailure();
}

final class RentalRateLimitedFailure extends RentalFailure {
  const RentalRateLimitedFailure({this.retryAfterSeconds});

  final int? retryAfterSeconds;
}

final class RentalCancelNotAllowedFailure extends RentalFailure {
  const RentalCancelNotAllowedFailure();
}

final class RentalPaymentFailedFailure extends RentalFailure {
  const RentalPaymentFailedFailure();
}

final class RentalValidationFailure extends RentalFailure {
  const RentalValidationFailure();
}

final class RentalUnknownFailure extends RentalFailure {
  const RentalUnknownFailure({this.statusCode, this.code});

  final int? statusCode;
  final String? code;
}
