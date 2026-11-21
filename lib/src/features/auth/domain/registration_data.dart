final class RegistrationData {
  const RegistrationData({
    required this.username,
    required this.email,
    required this.password,
    this.firstName,
    this.lastName,
  });

  final String username;
  final String email;
  final String password;
  final String? firstName;
  final String? lastName;
}
