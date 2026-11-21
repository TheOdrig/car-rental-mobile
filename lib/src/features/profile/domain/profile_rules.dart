import 'dart:convert';

import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:meta/meta.dart';

final _phonePattern = RegExp(r'^\+?[1-9]\d{6,14}$');
final _phoneSeparators = RegExp(r'[\s\-().]');

const maxNameLength = 50;
const maxPasswordLength = 72;
const minPasswordLength = 8;

String normalizePhoneNumber(String? value) =>
    (value ?? '').replaceAll(_phoneSeparators, '');

enum ProfileFieldIssue { firstNameTooLong, lastNameTooLong, phoneInvalid }

@immutable
class ProfileUpdate {
  const ProfileUpdate({
    this.firstName = '',
    this.lastName = '',
    this.phone = '',
  });

  final String firstName;
  final String lastName;
  final String phone;
}

@immutable
class ProfileIssues {
  const ProfileIssues({this.firstName, this.lastName, this.phone});

  final ProfileFieldIssue? firstName;
  final ProfileFieldIssue? lastName;
  final ProfileFieldIssue? phone;

  bool get isEmpty => firstName == null && lastName == null && phone == null;
}

ProfileIssues checkProfile(ProfileUpdate update) {
  final phone = update.phone;
  return ProfileIssues(
    firstName: update.firstName.trim().length > maxNameLength
        ? ProfileFieldIssue.firstNameTooLong
        : null,
    lastName: update.lastName.trim().length > maxNameLength
        ? ProfileFieldIssue.lastNameTooLong
        : null,
    phone:
        phone.isNotEmpty && !_phonePattern.hasMatch(normalizePhoneNumber(phone))
        ? ProfileFieldIssue.phoneInvalid
        : null,
  );
}

enum PasswordIssue {
  currentRequired,
  newTooShort,
  tooLong,
  tooManyBytes,
  confirmRequired,
  mismatch,
}

@immutable
class PasswordIssues {
  const PasswordIssues({this.current, this.next, this.confirm});

  final PasswordIssue? current;
  final PasswordIssue? next;
  final PasswordIssue? confirm;

  bool get isEmpty => current == null && next == null && confirm == null;
}

PasswordIssue? _tooLong(String value) {
  if (value.length > maxPasswordLength) return PasswordIssue.tooLong;
  if (utf8.encode(value).length > maxPasswordLength) {
    return PasswordIssue.tooManyBytes;
  }
  return null;
}

PasswordIssues checkPasswordChange({
  required String current,
  required String next,
  required String confirm,
}) {
  final PasswordIssue? confirmIssue;
  if (confirm.isEmpty) {
    confirmIssue = PasswordIssue.confirmRequired;
  } else if (next != confirm) {
    confirmIssue = PasswordIssue.mismatch;
  } else {
    confirmIssue = null;
  }
  return PasswordIssues(
    current: current.trim().isEmpty
        ? PasswordIssue.currentRequired
        : _tooLong(current),
    next: next.length < minPasswordLength
        ? PasswordIssue.newTooShort
        : _tooLong(next),
    confirm: confirmIssue,
  );
}

enum AvatarProblem { invalidType, tooLarge }

AvatarProblem? checkAvatarFile({
  required String mimeType,
  required int sizeBytes,
}) {
  if (!avatarMimeTypes.contains(mimeType)) return AvatarProblem.invalidType;
  if (sizeBytes > maxAvatarBytes) return AvatarProblem.tooLarge;
  return null;
}
