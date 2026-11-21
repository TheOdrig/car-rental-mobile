import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/change_password_screen.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_copy.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_validation.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_view_state.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_widgets.dart';
import 'package:flutter/widgets.dart';

void _noop() {}

void _noopForm(PasswordFormData form) {}

Widget changePasswordBody(
  ChangePasswordViewState state, {
  PasswordFormData? form,
}) {
  return ChangePasswordScreen(
    state: state,
    onBack: _noop,
    onSubmit: _noopForm,
    initialForm: form,
  );
}

const _filled = PasswordFormData(
  current: 'old-passphrase-1',
  next: 'new-passphrase-2',
  confirm: 'new-passphrase-2',
);

const _invalid = PasswordFormData(
  current: '',
  next: 'short',
  confirm: 'different',
);

GalleryState _state(
  String id,
  String label,
  String api,
  ChangePasswordViewState state, {
  PasswordFormData? form,
}) {
  return GalleryState(
    id: id,
    label: label,
    api: api,
    builder: (_) => changePasswordBody(state, form: form),
  );
}

final changePasswordScreen = GalleryScreen(
  id: 'change-password',
  title: 'Change password',
  slice: 'S6',
  decisionRefs: const ['F-08', 'PRF-02', 'AUT-03', 'D-08', 'D-21'],
  states: [
    _state(
      'default',
      'Default',
      'Empty form. The button stays disabled until a field has text (as on '
          'the web). The eye icons show or hide each field',
      const ChangePasswordViewState(),
    ),
    _state(
      'filled',
      'Filled in',
      'Ready to send: POST /api/v1/users/me/password with PasswordChangeRequest '
          '(currentPassword up to 72, newPassword 8 to 72); the confirmation '
          'is checked on the device and not sent',
      const ChangePasswordViewState(),
      form: _filled,
    ),
    _state(
      'validation',
      'Validation errors',
      'Blocked on the device before sending: current password missing, new '
          'password under 8 characters, confirmation different. Passwords over '
          '72 characters or 72 bytes get their own messages',
      ChangePasswordViewState(
        currentError: validatePasswordChange(_invalid).current,
        newError: validatePasswordChange(_invalid).next,
        confirmError: validatePasswordChange(_invalid).confirm,
      ),
      form: _invalid,
    ),
    _state(
      'submitting',
      'Submitting',
      'POST /api/v1/users/me/password in flight; fields and button disabled',
      const ChangePasswordViewState(submitting: true),
      form: _filled,
    ),
    _state(
      'wrong-current',
      'Wrong current password',
      'POST answered 400 INVALID_PASSWORD "Current password is incorrect"; '
          'the web recognises it by that code and text',
      const ChangePasswordViewState(
        note: ResultNote.error(
          ProfileCopy.incorrectCurrentMessage,
          title: ProfileCopy.incorrectCurrentTitle,
        ),
      ),
      form: _filled,
    ),
    _state(
      'same-password',
      'Same as current',
      'POST answered 400 INVALID_PASSWORD "New password must be different '
          'from current password"; the web shows the API message under its '
          'generic title',
      const ChangePasswordViewState(
        note: ResultNote.error(
          'New password must be different from current password',
          title: ProfileCopy.passwordChangeError,
        ),
      ),
      form: PasswordFormData(
        current: 'old-passphrase-1',
        next: 'old-passphrase-1',
        confirm: 'old-passphrase-1',
      ),
    ),
    _state(
      'failed',
      'Failed',
      'POST answered 5xx or no response; the form keeps what was typed',
      const ChangePasswordViewState(
        note: ResultNote.error(
          'An unexpected error occurred',
          title: ProfileCopy.passwordChangeError,
        ),
      ),
      form: _filled,
    ),
    _state(
      'success',
      'Success',
      'POST answered 200 {message}; the form is cleared as on the web. The '
          'API also revokes every refresh token of the account (what the app '
          'does next is open decision O-16)',
      const ChangePasswordViewState(
        note: ResultNote.success(ProfileCopy.passwordChangeSuccess),
      ),
    ),
  ],
  groups: const [
    ElementGroup(
      name:
          'Title "Change Password", description, fields Current Password, '
          'New Password, Confirm New Password, hint "Password must be at '
          'least 8 characters long", button "Update Password", show and hide '
          'toggles',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/widgets/security-settings/ui/'
          'security-settings-content.tsx; API PasswordChangeRequest',
    ),
    ElementGroup(
      name:
          'Validation messages: "Current password is required", "Password '
          'must be at least 8 characters", the 72 character and 72 byte '
          'limits, "Please confirm your password", "Passwords don\'t match"',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/user-settings/lib/validations.ts '
          '(passwordChangeSchema)',
    ),
    ElementGroup(
      name:
          '"Password changed successfully", "Failed to change password", '
          '"Incorrect current password" with "Please check your current '
          'password and try again"',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/auth/api/use-password.ts and '
          'src/shared/lib/toast.ts',
    ),
    ElementGroup(
      name:
          'Result messages as an inline banner instead of a toast; one '
          'column; the screen title "Security" is the web settings tab label',
      provenance: Provenance.proposed,
      source: 'Presentation detail not fixed by a decision',
    ),
  ],
  notRendered: const [
    'Confirm New Password is the web behaviour; D-08 dropped the confirm '
        'field only for register. Whether mobile keeps it is open decision '
        'O-15',
    'Two-factor switch: the web removed it because there is no feature '
        '(settings-honesty test); the API has none',
  ],
);
