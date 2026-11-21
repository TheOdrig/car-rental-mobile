sealed class AuthFailure implements Exception {
  const AuthFailure();
}

final class InvalidCredentialsFailure extends AuthFailure {
  const InvalidCredentialsFailure();
}

final class UserAlreadyExistsFailure extends AuthFailure {
  const UserAlreadyExistsFailure();
}

final class RateLimitedFailure extends AuthFailure {
  const RateLimitedFailure({this.retryAfterSeconds});

  final int? retryAfterSeconds;
}

final class ValidationFailure extends AuthFailure {
  const ValidationFailure(this.fieldErrors);

  final Map<String, String> fieldErrors;
}

final class NetworkFailure extends AuthFailure {
  const NetworkFailure();
}

final class UnknownFailure extends AuthFailure {
  const UnknownFailure({this.statusCode, this.code});

  final int? statusCode;
  final String? code;
}
