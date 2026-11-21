sealed class ProfileFailure implements Exception {
  const ProfileFailure();
}

final class ProfileNetworkFailure extends ProfileFailure {
  const ProfileNetworkFailure();
}

final class ProfileValidationFailure extends ProfileFailure {
  const ProfileValidationFailure({this.message, this.fieldErrors = const {}});

  final String? message;
  final Map<String, String> fieldErrors;
}

final class PasswordIncorrectFailure extends ProfileFailure {
  const PasswordIncorrectFailure();
}

final class PasswordRejectedFailure extends ProfileFailure {
  const PasswordRejectedFailure({this.message});

  final String? message;
}

final class AvatarRejectedFailure extends ProfileFailure {
  const AvatarRejectedFailure({this.message});

  final String? message;
}

final class ProfileUnknownFailure extends ProfileFailure {
  const ProfileUnknownFailure({this.statusCode, this.code, this.message});

  final int? statusCode;
  final String? code;
  final String? message;
}
