import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:car_rental_mobile/src/dev_gallery/profile_fixture_data.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_copy.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_edit_screen.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_validation.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_view_state.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_widgets.dart';
import 'package:flutter/widgets.dart';

void _noop() {}

void _noopForm(ProfileFormData form) {}

Widget profileEditBody(ProfileEditViewState state, {ProfileFormData? form}) {
  return ProfileEditScreen(
    state: state,
    imageBuilder: fixtureImageBuilder,
    onBack: _noop,
    onRetry: _noop,
    onSave: _noopForm,
    onChangePhoto: _noop,
    onRemovePhoto: _noop,
    initialForm: form,
  );
}

ProfileEditViewState _ready(
  ProfileDetails profile, {
  AvatarBusy avatarBusy = AvatarBusy.none,
  bool saving = false,
  ProfileFormErrors errors = const ProfileFormErrors(),
  String? phoneError,
  ResultNote? note,
}) {
  return ProfileEditViewState(
    profile: profile,
    avatarBusy: avatarBusy,
    saving: saving,
    firstNameError: errors.firstName,
    lastNameError: errors.lastName,
    phoneError: phoneError ?? errors.phone,
    note: note,
  );
}

const _edited = ProfileFormData(
  firstName: 'Jordan',
  lastName: 'Rivers-Hale',
  phone: '+90 555 987-65 43',
);

final _invalid = ProfileFormData(
  firstName: 'Jordan',
  lastName: 'R' * 51,
  phone: '12345',
);

const _uploadFailedNote = ResultNote.error(
  ProfileCopy.avatarStoreFallback,
  title: ProfileCopy.avatarUploadError,
);

GalleryState _state(
  String id,
  String label,
  String api,
  ProfileEditViewState state, {
  ProfileFormData? form,
}) {
  return GalleryState(
    id: id,
    label: label,
    api: api,
    builder: (_) => profileEditBody(state, form: form),
  );
}

final profileEditScreen = GalleryScreen(
  id: 'profile-edit',
  title: 'Profile',
  slice: 'S6',
  decisionRefs: const ['F-08', 'PRF-01', 'PRF-03', 'D-02', 'D-21'],
  states: [
    _state(
      'default',
      'Default',
      'GET /api/v1/users/me/profile returned UserDto (firstName, lastName, '
          'phone, email, emailVerified, avatarUrl). Email is read only; Save '
          'Changes stays disabled until a field changes (as on the web). '
          'Images need bearer headers: DMG-03/PRF-03 stay open, the gallery '
          'draws local placeholders',
      _ready(fixtureProfile),
    ),
    _state(
      'no-photo',
      'No photo',
      'UserDto without avatarUrl: initials, no Remove Photo button',
      _ready(fixtureProfileNoPhoto),
    ),
    _state(
      'email-not-verified',
      'Email not verified',
      'UserDto.emailVerified false: the Not verified badge. The API has no '
          'resend or verify endpoint, so the badge is the whole feature',
      _ready(fixtureProfileUnverified),
    ),
    _state(
      'loading',
      'Loading',
      'GET /api/v1/users/me/profile in flight; skeleton as on the web',
      const ProfileEditViewState(status: ProfileLoadStatus.loading),
    ),
    _state(
      'load-error',
      'Load error',
      'GET /api/v1/users/me/profile failed (network, 5xx or 401 after a '
          'failed refresh). Message is the API message, else the web fallback',
      const ProfileEditViewState(status: ProfileLoadStatus.failure),
    ),
    _state(
      'avatar-uploading',
      'Photo uploading',
      'POST /api/v1/users/me/avatar (multipart field avatar) in flight; the '
          'camera button and Remove Photo are disabled',
      _ready(fixtureProfile, avatarBusy: AvatarBusy.uploading),
    ),
    _state(
      'avatar-removing',
      'Photo removing',
      'DELETE /api/v1/users/me/avatar in flight',
      _ready(fixtureProfile, avatarBusy: AvatarBusy.removing),
    ),
    _state(
      'avatar-invalid-type',
      'Photo: wrong type',
      'Checked on the device before sending (JPEG, PNG, GIF, WebP); the API '
          'also answers 400 FILE_UPLOAD_ERROR',
      _ready(
        fixtureProfile,
        note: const ResultNote.error(ProfileCopy.avatarInvalidType),
      ),
    ),
    _state(
      'avatar-too-large',
      'Photo: too large',
      'Checked on the device before sending (5 MB, auth.avatar.max-file-size-'
          'bytes=5242880); the API also answers 400 FILE_UPLOAD_ERROR',
      _ready(
        fixtureProfile,
        note: const ResultNote.error(ProfileCopy.avatarTooLarge),
      ),
    ),
    _state(
      'avatar-upload-failed',
      'Photo: upload failed',
      'POST /api/v1/users/me/avatar answered 5xx or no response; the web '
          'shows its safe fallback message',
      _ready(fixtureProfile, note: _uploadFailedNote),
    ),
    _state(
      'avatar-uploaded',
      'Photo uploaded',
      'POST /api/v1/users/me/avatar answered 200 AvatarUploadResponse '
          '(avatarUrl, message); the profile is read again',
      _ready(
        fixtureProfile,
        note: const ResultNote.success(ProfileCopy.avatarUploadSuccess),
      ),
    ),
    _state(
      'avatar-removed',
      'Photo removed',
      'DELETE /api/v1/users/me/avatar answered 200; the profile is read '
          'again and has no avatarUrl',
      _ready(
        fixtureProfileNoPhoto,
        note: const ResultNote.success(ProfileCopy.avatarDeleteSuccess),
      ),
    ),
    _state(
      'saving',
      'Saving',
      'PUT /api/v1/users/me/profile in flight (ProfileUpdateRequest: '
          'firstName, lastName, phone). Phone is sent without spaces and '
          'dashes; empty fields are omitted',
      _ready(fixtureProfile, saving: true),
      form: _edited,
    ),
    _state(
      'validation',
      'Validation errors',
      'Blocked on the device before sending: names over 50 characters and a '
          'phone number that is not an international number of 7 to 15 digits '
          'after removing spaces, dashes, dots and parentheses',
      _ready(fixtureProfile, errors: validateProfile(_invalid)),
      form: _invalid,
    ),
    _state(
      'server-validation',
      'Server field error',
      'PUT answered 400 VALIDATION_FAILED with errors [{field: phone, '
          'message}]; the message is shown under the field and the web toast '
          'title above',
      _ready(
        fixtureProfile,
        phoneError: 'must match the expected phone pattern',
        note: const ResultNote.error(
          'Validation failed',
          title: ProfileCopy.updateError,
        ),
      ),
      form: const ProfileFormData(
        firstName: 'Jordan',
        lastName: 'Rivers',
        phone: '+905551234568',
      ),
    ),
    _state(
      'save-failed',
      'Save failed',
      'PUT answered 5xx or no response; the form keeps what was typed',
      _ready(
        fixtureProfile,
        note: const ResultNote.error(
          'An unexpected error occurred',
          title: ProfileCopy.updateError,
        ),
      ),
      form: _edited,
    ),
    _state(
      'saved',
      'Saved',
      'PUT answered 200 UserDto; the profile is replaced and Save Changes is '
          'disabled again',
      _ready(
        fixtureProfileSaved,
        note: const ResultNote.success(ProfileCopy.updateSuccess),
      ),
    ),
  ],
  groups: const [
    ElementGroup(
      name:
          'Fields First Name, Last Name, Email (read only, "Email cannot be '
          'changed"), Phone Number with placeholder and hint, Save Changes '
          'disabled until changed',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/user-settings/ui/'
          'personal-details-form.tsx; API ProfileUpdateRequest (firstName, '
          'lastName up to 50, phone pattern)',
    ),
    ElementGroup(
      name: 'Verified and Not verified badges',
      provenance: Provenance.verified,
      source:
          'car-rental-web personal-details-form.tsx and '
          'settings/__tests__/profile-verification.test.tsx; UserDto.'
          'emailVerified',
    ),
    ElementGroup(
      name:
          'Validation messages: name length, "Invalid phone number format (7 '
          'to 15 digits, optional leading +, e.g. +1234567890)"',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/user-settings/lib/validations.ts '
          '(profileSchema, normalizePhone)',
    ),
    ElementGroup(
      name:
          'Avatar actions "Change profile picture", "Remove Photo", picture '
          'alt "Profile picture", the allowed types and 5 MB limit messages',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/user-settings/ui/profile-picture.tsx '
          'and api/use-avatar.ts; API AvatarStorageServiceImpl',
    ),
    ElementGroup(
      name:
          'Result messages "Profile updated successfully", "Failed to update '
          'profile", "Avatar uploaded successfully", "Failed to upload '
          'avatar", "Avatar deleted successfully", "Failed to delete avatar"',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/shared/lib/toast.ts (toastMessages.profile) '
          'and the use-profile and use-avatar hooks',
    ),
    ElementGroup(
      name:
          'Load error "Error loading profile" with the fallback "Failed to '
          'load profile data. Please try again." and Try Again',
      provenance: Provenance.verified,
      source: 'car-rental-web settings/profile/profile-settings-content.tsx',
    ),
    ElementGroup(
      name:
          'Result messages as inline banners instead of toasts, the camera '
          'button on the avatar, one-column field layout',
      provenance: Provenance.proposed,
      source:
          'Presentation detail: the web shows toasts and a two-column form '
          'on wide screens',
    ),
  ],
  notRendered: const [
    'The photo picker and camera: needs a decision and a dependency (O-14); '
        'the camera button only calls the change-photo callback',
    'Email change, username change, notification settings: the API has no '
        'such endpoints and the web page does not offer them',
    'Payment Methods tab of the web settings: open decision O-17',
  ],
);
