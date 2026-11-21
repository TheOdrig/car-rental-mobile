sealed class DamageFailure implements Exception {
  const DamageFailure();
}

final class DamageNetworkFailure extends DamageFailure {
  const DamageNetworkFailure();
}

final class DamageUncertainFailure extends DamageFailure {
  const DamageUncertainFailure();
}

final class DamageNotFoundFailure extends DamageFailure {
  const DamageNotFoundFailure();
}

final class DamageDisputeRejectedFailure extends DamageFailure {
  const DamageDisputeRejectedFailure({this.message});

  final String? message;
}

final class DamageValidationFailure extends DamageFailure {
  const DamageValidationFailure({this.message});

  final String? message;
}

final class DamageUnknownFailure extends DamageFailure {
  const DamageUnknownFailure({this.statusCode, this.code, this.message});

  final int? statusCode;
  final String? code;
  final String? message;
}
