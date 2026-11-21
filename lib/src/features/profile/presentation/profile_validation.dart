import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_rules.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_copy.dart';
import 'package:flutter/foundation.dart';

export 'package:car_rental_mobile/src/features/profile/domain/profile_rules.dart'
    show maxNameLength, maxPasswordLength, minPasswordLength;

String normalizePhone(String? value) => normalizePhoneNumber(value);

String? profileFieldIssueText(ProfileFieldIssue? issue) => switch (issue) {
  ProfileFieldIssue.firstNameTooLong => ProfileCopy.firstNameTooLong,
  ProfileFieldIssue.lastNameTooLong => ProfileCopy.lastNameTooLong,
  ProfileFieldIssue.phoneInvalid => ProfileCopy.phoneInvalid,
  null => null,
};

String? passwordIssueText(PasswordIssue? issue) => switch (issue) {
  PasswordIssue.currentRequired => ProfileCopy.currentPasswordRequired,
  PasswordIssue.newTooShort => ProfileCopy.newPasswordTooShort,
  PasswordIssue.tooLong => ProfileCopy.passwordTooLong,
  PasswordIssue.tooManyBytes => ProfileCopy.passwordTooManyBytes,
  PasswordIssue.confirmRequired => ProfileCopy.confirmRequired,
  PasswordIssue.mismatch => ProfileCopy.passwordsMismatch,
  null => null,
};

@immutable
class ProfileFormData {
  const ProfileFormData({
    this.firstName = '',
    this.lastName = '',
    this.phone = '',
  });

  factory ProfileFormData.of(ProfileDetails profile) => ProfileFormData(
    firstName: profile.firstName ?? '',
    lastName: profile.lastName ?? '',
    phone: profile.phone ?? '',
  );

  final String firstName;
  final String lastName;
  final String phone;

  bool sameAs(ProfileFormData other) =>
      firstName.trim() == other.firstName.trim() &&
      lastName.trim() == other.lastName.trim() &&
      normalizePhone(phone) == normalizePhone(other.phone);
}

@immutable
class ProfileFormErrors {
  const ProfileFormErrors({this.firstName, this.lastName, this.phone});

  final String? firstName;
  final String? lastName;
  final String? phone;

  bool get isEmpty => firstName == null && lastName == null && phone == null;
}

ProfileFormErrors validateProfile(ProfileFormData form) {
  final issues = checkProfile(
    ProfileUpdate(
      firstName: form.firstName,
      lastName: form.lastName,
      phone: form.phone,
    ),
  );
  return ProfileFormErrors(
    firstName: profileFieldIssueText(issues.firstName),
    lastName: profileFieldIssueText(issues.lastName),
    phone: profileFieldIssueText(issues.phone),
  );
}

@immutable
class PasswordFormData {
  const PasswordFormData({
    this.current = '',
    this.next = '',
    this.confirm = '',
  });

  final String current;
  final String next;
  final String confirm;
}

@immutable
class PasswordFormErrors {
  const PasswordFormErrors({this.current, this.next, this.confirm});

  final String? current;
  final String? next;
  final String? confirm;

  bool get isEmpty => current == null && next == null && confirm == null;
}

PasswordFormErrors validatePasswordChange(PasswordFormData form) {
  final issues = checkPasswordChange(
    current: form.current,
    next: form.next,
    confirm: form.confirm,
  );
  return PasswordFormErrors(
    current: passwordIssueText(issues.current),
    next: passwordIssueText(issues.next),
    confirm: passwordIssueText(issues.confirm),
  );
}

String _clean(String? value) {
  final text = (value ?? '').trim();
  return text == 'null' || text == 'undefined' ? '' : text;
}

String profileDisplayName(ProfileDetails profile) {
  final full = [
    _clean(profile.firstName),
    _clean(profile.lastName),
  ].where((part) => part.isNotEmpty).join(' ');
  if (full.isNotEmpty) return full;
  final username = _clean(profile.username);
  if (username.isNotEmpty) return username;
  final email = _clean(profile.email);
  return email.isNotEmpty ? email : ProfileCopy.userFallback;
}

String profileInitials(ProfileDetails profile) {
  final first = _clean(profile.firstName);
  final last = _clean(profile.lastName);
  if (first.isNotEmpty && last.isNotEmpty) {
    return '${first[0]}${last[0]}'.toUpperCase();
  }
  final source = first.isNotEmpty
      ? first
      : last.isNotEmpty
      ? last
      : _clean(profile.username).isNotEmpty
      ? _clean(profile.username)
      : _clean(profile.email);
  if (source.isEmpty) return '?';
  return source
      .substring(0, source.length < 2 ? source.length : 2)
      .toUpperCase();
}

String profileEmailLine(ProfileDetails profile) {
  final email = _clean(profile.email);
  return email.isEmpty ? ProfileCopy.noEmail : email;
}

String? avatarFileProblem({required String mimeType, required int sizeBytes}) {
  return avatarProblemText(
    checkAvatarFile(mimeType: mimeType, sizeBytes: sizeBytes),
  );
}

String? avatarProblemText(AvatarProblem? problem) => switch (problem) {
  AvatarProblem.invalidType => ProfileCopy.avatarInvalidType,
  AvatarProblem.tooLarge => ProfileCopy.avatarTooLarge,
  null => null,
};
