import 'package:car_rental_mobile/src/dev_gallery/profile_fixture_data.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_copy.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_validation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PRF-01 profile form', () {
    test('a valid form has no errors', () {
      const form = ProfileFormData(
        firstName: 'Jordan',
        lastName: 'Rivers',
        phone: '+905551234567',
      );
      expect(validateProfile(form).isEmpty, isTrue);
    });

    test('an empty phone is allowed', () {
      expect(validateProfile(const ProfileFormData()).isEmpty, isTrue);
    });

    test('names are checked after trimming at 50 characters', () {
      expect(
        validateProfile(ProfileFormData(firstName: '${'a' * 50}   ')).firstName,
        isNull,
      );
      final errors = validateProfile(
        ProfileFormData(firstName: 'a' * 51, lastName: 'b' * 51),
      );
      expect(errors.firstName, ProfileCopy.firstNameTooLong);
      expect(errors.lastName, ProfileCopy.lastNameTooLong);
    });

    test('phone separators are removed before the pattern is applied', () {
      expect(normalizePhone('+90 555 111-22 33'), '+905551112233');
      expect(normalizePhone('(555) 111.2233'), '5551112233');
      expect(
        validateProfile(const ProfileFormData(phone: '+90 555 111-22 33'))
            .phone,
        isNull,
      );
    });

    test('a phone the API pattern would reject is blocked', () {
      for (final phone in [
        '12345',
        '0123456',
        '+1234',
        'abc',
        '1234567890123456',
      ]) {
        expect(
          validateProfile(ProfileFormData(phone: phone)).phone,
          ProfileCopy.phoneInvalid,
          reason: phone,
        );
      }
      for (final phone in ['1234567', '+123456789012345']) {
        expect(
          validateProfile(ProfileFormData(phone: phone)).phone,
          isNull,
          reason: phone,
        );
      }
    });

    test('sameAs ignores spacing in names and phone separators', () {
      const a = ProfileFormData(
        firstName: ' Jordan ',
        phone: '+90 555 123-45 67',
      );
      const b = ProfileFormData(firstName: 'Jordan', phone: '+905551234567');
      expect(a.sameAs(b), isTrue);
      expect(a.sameAs(const ProfileFormData(firstName: 'Jo')), isFalse);
    });
  });

  group('PRF-02 password form', () {
    test('a valid form has no errors', () {
      const form = PasswordFormData(
        current: 'old-passphrase',
        next: 'new-passphrase',
        confirm: 'new-passphrase',
      );
      expect(validatePasswordChange(form).isEmpty, isTrue);
    });

    test('required, length and confirmation messages follow the web', () {
      final errors = validatePasswordChange(
        const PasswordFormData(next: 'short', confirm: 'other'),
      );
      expect(errors.current, ProfileCopy.currentPasswordRequired);
      expect(errors.next, ProfileCopy.newPasswordTooShort);
      expect(errors.confirm, ProfileCopy.passwordsMismatch);
      expect(
        validatePasswordChange(const PasswordFormData(next: 'long-enough'))
            .confirm,
        ProfileCopy.confirmRequired,
      );
    });

    test('72 characters pass, 73 do not', () {
      final ok = 'a' * 72;
      expect(
        validatePasswordChange(
          PasswordFormData(current: ok, next: ok, confirm: ok),
        ).isEmpty,
        isTrue,
      );
      final long = 'a' * 73;
      final errors = validatePasswordChange(
        PasswordFormData(current: long, next: long, confirm: long),
      );
      expect(errors.current, ProfileCopy.passwordTooLong);
      expect(errors.next, ProfileCopy.passwordTooLong);
    });

    test('72 bytes is the limit, not 72 characters', () {
      final multibyte = 'é' * 40;
      final errors = validatePasswordChange(
        PasswordFormData(
          current: multibyte,
          next: multibyte,
          confirm: multibyte,
        ),
      );
      expect(errors.next, ProfileCopy.passwordTooManyBytes);
    });
  });

  group('display name and initials', () {
    test('first and last name win, then username, then email', () {
      expect(profileDisplayName(fixtureProfile), 'Jordan Rivers');
      expect(profileDisplayName(fixtureProfileNameless), 'sam.test');
      expect(
        profileDisplayName(
          const ProfileDetails(id: 1, username: ' ', email: 'a@b.co'),
        ),
        'a@b.co',
      );
      expect(
        profileDisplayName(const ProfileDetails(id: 1, username: '')),
        ProfileCopy.userFallback,
      );
    });

    test('initials come from the names, else the first two letters', () {
      expect(profileInitials(fixtureProfile), 'JR');
      expect(profileInitials(fixtureProfileNameless), 'SA');
      expect(profileInitials(const ProfileDetails(id: 1, username: '')), '?');
      expect(
        profileInitials(
          const ProfileDetails(id: 1, username: 'x', firstName: 'ada'),
        ),
        'AD',
      );
    });

    test('a missing email reads No email', () {
      expect(profileEmailLine(fixtureProfileNameless), ProfileCopy.noEmail);
      expect(profileEmailLine(fixtureProfile), 'jordan.rivers@example.com');
    });
  });

  group('PRF-03 avatar file check', () {
    test('only JPEG, PNG, GIF and WebP up to 5 MB pass', () {
      expect(
        avatarFileProblem(mimeType: 'image/png', sizeBytes: maxAvatarBytes),
        isNull,
      );
      expect(avatarFileProblem(mimeType: 'image/webp', sizeBytes: 10), isNull);
      expect(
        avatarFileProblem(mimeType: 'image/svg+xml', sizeBytes: 10),
        ProfileCopy.avatarInvalidType,
      );
      expect(
        avatarFileProblem(
          mimeType: 'image/jpeg',
          sizeBytes: maxAvatarBytes + 1,
        ),
        ProfileCopy.avatarTooLarge,
      );
    });
  });
}
