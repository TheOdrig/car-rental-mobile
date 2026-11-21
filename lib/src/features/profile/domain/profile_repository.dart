import 'dart:typed_data';

import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_rules.dart';
import 'package:meta/meta.dart';

@immutable
final class AvatarFile {
  const AvatarFile({
    required this.name,
    required this.mimeType,
    required this.bytes,
  });

  final String name;
  final String mimeType;
  final Uint8List bytes;
}

abstract interface class ProfileRepository {
  Future<ProfileDetails> profile();

  Future<ProfileDetails> updateProfile(ProfileUpdate update);

  Future<void> changePassword({required String current, required String next});

  Future<String?> uploadAvatar(AvatarFile file);

  Future<void> removeAvatar();
}
