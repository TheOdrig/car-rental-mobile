final class UserProfile {
  const UserProfile({
    required this.username,
    this.id,
    this.email,
    this.firstName,
    this.lastName,
    this.phone,
    this.emailVerified = false,
  });

  final int? id;
  final String username;
  final String? email;
  final String? firstName;
  final String? lastName;
  final String? phone;
  final bool emailVerified;
}
