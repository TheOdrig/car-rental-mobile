import 'dart:convert';

import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_copy.dart';
import 'package:flutter/foundation.dart';

final _phonePattern = RegExp(r'^\+?[1-9]\d{6,14}$');
final _phoneSeparators = RegExp(r'[\s\-().]');

const maxNameLength = 50;
const maxPasswordLength = 72;
const minPasswordLength = 8;

String normalizePhone(String? value) =>
    (value ?? '').replaceAll(_phoneSeparators, '');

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
  final phone = form.phone;
  return ProfileFormErrors(
    firstName: form.firstName.trim().length > maxNameLength
        ? ProfileCopy.firstNameTooLong
        : null,
    lastName: form.lastName.trim().length > maxNameLength
        ? ProfileCopy.lastNameTooLong
        : null,
    phone: phone.isNotEmpty && !_phonePattern.hasMatch(normalizePhone(phone))
        ? ProfileCopy.phoneInvalid
        : null,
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

String? _tooLong(String value) {
  if (value.length > maxPasswordLength) return ProfileCopy.passwordTooLong;
  if (utf8.encode(value).length > maxPasswordLength) {
    return ProfileCopy.passwordTooManyBytes;
  }
  return null;
}

PasswordFormErrors validatePasswordChange(PasswordFormData form) {
  final String? confirm;
  if (form.confirm.isEmpty) {
    confirm = ProfileCopy.confirmRequired;
  } else if (form.next != form.confirm) {
    confirm = ProfileCopy.passwordsMismatch;
  } else {
    confirm = null;
  }
  return PasswordFormErrors(
    current: form.current.isEmpty
        ? ProfileCopy.currentPasswordRequired
        : _tooLong(form.current),
    next: form.next.length < minPasswordLength
        ? ProfileCopy.newPasswordTooShort
        : _tooLong(form.next),
    confirm: confirm,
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
  if (!avatarMimeTypes.contains(mimeType)) return ProfileCopy.avatarInvalidType;
  if (sizeBytes > maxAvatarBytes) return ProfileCopy.avatarTooLarge;
  return null;
}
