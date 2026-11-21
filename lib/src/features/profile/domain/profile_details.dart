import 'package:meta/meta.dart';

@immutable
final class ProfileDetails {
  const ProfileDetails({
    required this.id,
    required this.username,
    this.email,
    this.firstName,
    this.lastName,
    this.phone,
    this.avatarUrl,
    this.emailVerified,
  });

  final int id;
  final String username;
  final String? email;
  final String? firstName;
  final String? lastName;
  final String? phone;
  final String? avatarUrl;
  final bool? emailVerified;

  bool get hasAvatar => avatarUrl != null && avatarUrl!.trim().isNotEmpty;

  ProfileDetails withAvatar(String? url) => ProfileDetails(
    id: id,
    username: username,
    email: email,
    firstName: firstName,
    lastName: lastName,
    phone: phone,
    avatarUrl: url,
    emailVerified: emailVerified,
  );
}

const maxAvatarBytes = 5 * 1024 * 1024;

const avatarMimeTypes = <String>[
  'image/jpeg',
  'image/png',
  'image/gif',
  'image/webp',
];
