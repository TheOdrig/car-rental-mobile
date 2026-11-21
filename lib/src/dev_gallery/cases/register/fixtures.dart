import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/auth_copy.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/register_screen.dart';
import 'package:flutter/widgets.dart';

void _noop() {}

void _noopSubmit(RegisterFormData data) {}

const _filled = RegisterFormData(
  username: 'jane.doe',
  email: 'jane.doe@example.com',
  password: 'correct-horse',
  firstName: 'Jane',
  lastName: 'Doe',
);

Widget _screen(RegisterViewState state, {RegisterFormData? initial}) {
  return RegisterScreen(
    state: state,
    onSubmit: _noopSubmit,
    onLogin: _noop,
    onDismissError: _noop,
    initial: initial,
  );
}

final registerScreen = GalleryScreen(
  id: 'register',
  title: 'Register',
  decisionRefs: const ['F-02', 'AUT-05', 'D-02', 'D-03'],
  states: [
    GalleryState(
      id: 'default',
      label: 'Default',
      api:
          'POST /api/v1/auth/register: username 3-50, email max 100, '
          'password 8-72, firstName and lastName optional max 50; 201 on '
          'success',
      builder: (_) => _screen(const RegisterViewState()),
    ),
    GalleryState(
      id: 'validation-errors',
      label: 'Client validation errors',
      api:
          'Checked on the device before sending; the same rules the API '
          'enforces with 400 and field errors',
      builder: (_) => _screen(
        const RegisterViewState(
          usernameError: AuthCopy.usernameTooShort,
          emailError: AuthCopy.emailInvalid,
          passwordError: AuthCopy.passwordTooShort,
        ),
        initial: const RegisterFormData(
          username: 'jd',
          email: 'jane.doe@',
          password: 'short',
        ),
      ),
    ),
    GalleryState(
      id: 'conflict',
      label: 'Username or email taken (409)',
      api:
          '409 application/problem+json, code USER_ALREADY_EXISTS, detail '
          '"Username is already taken!" or "Email is already in use!"',
      builder: (_) => _screen(
        const RegisterViewState(status: RegisterStatus.conflict),
        initial: _filled,
      ),
    ),
    GalleryState(
      id: 'submitting',
      label: 'Submitting',
      api: 'Request in flight; fields and button disabled',
      builder: (_) => _screen(
        const RegisterViewState(status: RegisterStatus.submitting),
        initial: _filled,
      ),
    ),
    GalleryState(
      id: 'error',
      label: 'Server error',
      api: 'No response, timeout or 5xx application/problem+json',
      builder: (_) => _screen(
        const RegisterViewState(status: RegisterStatus.failure),
        initial: _filled,
      ),
    ),
  ],
  groups: const [
    ElementGroup(
      name:
          'Field set: username, email, password, optional first and last name',
      provenance: Provenance.verified,
      source:
          'car-rental-api auth/internal/dto/RegisterRequest.java '
          '(validation annotations)',
    ),
    ElementGroup(
      name: 'Heading and subtitle',
      provenance: Provenance.verified,
      source: 'car-rental-web src/app/(auth)/register/page.tsx',
    ),
    ElementGroup(
      name: 'Field labels, placeholders, required marker, password toggle',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/auth/ui/register-form.tsx; '
          'src/shared/ui/form-field.tsx',
    ),
    ElementGroup(
      name: 'Create Account button, Creating account label, Log In prompt',
      provenance: Provenance.verified,
      source: 'car-rental-web src/features/auth/ui/register-form.tsx',
    ),
    ElementGroup(
      name: 'Validation messages',
      provenance: Provenance.verified,
      source: 'car-rental-web src/features/auth/ui/register-form.tsx',
    ),
    ElementGroup(
      name: 'Conflict message (USER_ALREADY_EXISTS)',
      provenance: Provenance.verified,
      source: 'car-rental-web src/shared/api/error.ts API_ERROR_MESSAGES',
    ),
    ElementGroup(
      name: 'Server error message',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/auth/ui/register-form.tsx '
          '(registration fallback)',
    ),
    ElementGroup(
      name: 'Layout, spacing, two-column name row, scrolling',
      provenance: Provenance.proposed,
      source: 'Presentation detail not fixed by a decision',
    ),
  ],
  status: 'implemented',
  slice: 'S2',
  notRendered: const [
    'Confirm password and terms checkbox (web only; not part of the API '
        'request and not decided for mobile)',
    'Password strength indicator (web only; not decided for mobile)',
    'Social sign-in buttons and divider (AUT-07 and F-10 are open)',
  ],
);
