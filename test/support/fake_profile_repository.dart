import 'package:car_rental_mobile/src/features/profile/domain/avatar_picker.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_repository.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_rules.dart';

class FakeProfileRepository implements ProfileRepository {
  Future<ProfileDetails> Function()? onProfile;
  Future<ProfileDetails> Function(ProfileUpdate update)? onUpdate;
  Future<void> Function(String current, String next)? onPassword;
  Future<String?> Function(AvatarFile file)? onUpload;
  Future<void> Function()? onRemove;

  final List<ProfileUpdate> updates = [];
  final List<(String, String)> passwords = [];
  final List<AvatarFile> uploads = [];
  int profileCalls = 0;
  int removeCalls = 0;

  @override
  Future<ProfileDetails> profile() {
    profileCalls++;
    final handler = onProfile;
    if (handler == null) throw StateError('no profile handler');
    return handler();
  }

  @override
  Future<ProfileDetails> updateProfile(ProfileUpdate update) {
    updates.add(update);
    final handler = onUpdate;
    if (handler == null) throw StateError('no update handler');
    return handler(update);
  }

  @override
  Future<void> changePassword({required String current, required String next}) {
    passwords.add((current, next));
    final handler = onPassword;
    return handler == null ? Future.value() : handler(current, next);
  }

  @override
  Future<String?> uploadAvatar(AvatarFile file) {
    uploads.add(file);
    final handler = onUpload;
    if (handler == null) throw StateError('no upload handler');
    return handler(file);
  }

  @override
  Future<void> removeAvatar() {
    removeCalls++;
    final handler = onRemove;
    return handler == null ? Future.value() : handler();
  }
}

class FakeAvatarPicker implements AvatarPicker {
  Future<PickedAvatar?> Function()? onPick;
  int picks = 0;

  @override
  Future<PickedAvatar?> pick() {
    picks++;
    final handler = onPick;
    return handler == null ? Future.value() : handler();
  }
}
