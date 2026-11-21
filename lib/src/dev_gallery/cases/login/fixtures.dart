import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/login_screen.dart';
import 'package:flutter/widgets.dart';

void _noop() {}

void _noopSubmit(String username, String password) {}

Widget _screen(LoginViewState state, {bool filled = true}) {
  return LoginScreen(
    state: state,
    onSubmit: _noopSubmit,
    onForgotPassword: _noop,
    onCreateAccount: _noop,
    onDismissError: _noop,
    initialUsername: filled ? 'jane.doe' : '',
    initialPassword: filled ? 'correct-horse' : '',
  );
}

const _problemLogin401 =
    '401 application/problem+json, code AUTHENTICATION_FAILED, '
    'detail "Authentication failed. Please check your credentials."';

final loginScreen = GalleryScreen(
  id: 'login',
  title: 'Login',
  decisionRefs: const ['F-02', 'AUT-01', 'D-02', 'D-03'],
  states: [
    GalleryState(
      id: 'default',
      label: 'Default',
      api:
          'POST /api/v1/auth/login with username and password (200 on success)',
      builder: (_) => _screen(const LoginViewState(), filled: false),
    ),
    GalleryState(
      id: 'submitting',
      label: 'Submitting',
      api: 'Request in flight; fields and button disabled',
      builder: (_) =>
          _screen(const LoginViewState(status: LoginStatus.submitting)),
    ),
    GalleryState(
      id: 'invalid-credentials',
      label: 'Invalid credentials',
      api: _problemLogin401,
      builder: (_) =>
          _screen(const LoginViewState(status: LoginStatus.invalidCredentials)),
    ),
    GalleryState(
      id: 'rate-limited',
      label: 'Rate limited (429)',
      api:
          '429 application/problem+json, code RATE_LIMIT_EXCEEDED, '
          'details.retryAfterSeconds 45, Retry-After header',
      builder: (_) => _screen(
        const LoginViewState(
          status: LoginStatus.rateLimited,
          retryAfterSeconds: 45,
        ),
      ),
    ),
    GalleryState(
      id: 'error',
      label: 'Network or server error',
      api: 'No response, timeout or 5xx application/problem+json',
      builder: (_) =>
          _screen(const LoginViewState(status: LoginStatus.failure)),
    ),
  ],
  groups: const [
    ElementGroup(
      name: 'Brand name, heading and subtitle',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/shared/config/constants.ts; '
          'src/app/(auth)/login/page.tsx',
    ),
    ElementGroup(
      name: 'Field labels, placeholders, show and hide password labels',
      provenance: Provenance.verified,
      source: 'car-rental-web src/features/auth/ui/login-form.tsx',
    ),
    ElementGroup(
      name: 'Log In button, Signing in label, Forgot Password link',
      provenance: Provenance.verified,
      source: 'car-rental-web src/features/auth/ui/login-form.tsx',
    ),
    ElementGroup(
      name: 'Create Account prompt and link',
      provenance: Provenance.verified,
      source: 'car-rental-web src/app/(auth)/login/page.tsx',
    ),
    ElementGroup(
      name: 'Invalid credentials message',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/auth/ui/login-form.tsx '
          '(fallback of getFormErrorMessage)',
    ),
    ElementGroup(
      name: 'Rate-limited message',
      provenance: Provenance.verified,
      source: 'car-rental-web src/shared/api/error.ts rateLimitMessage',
    ),
    ElementGroup(
      name: 'Error banner and Dismiss error label',
      provenance: Provenance.verified,
      source: 'car-rental-web src/features/auth/ui/form-error.tsx',
    ),
    ElementGroup(
      name: 'Network or server error message',
      provenance: Provenance.proposed,
      source:
          'No web source: the web shows the invalid-credentials text for '
          'every login failure',
    ),
    ElementGroup(
      name: 'Layout, spacing, scrolling, banner placement',
      provenance: Provenance.proposed,
      source: 'Presentation detail not fixed by a decision',
    ),
  ],
  status: 'implemented',
  slice: 'S2',
  notRendered: const [
    'Social sign-in buttons and divider (AUT-07 and F-10 are open)',
    'Back to Home link (no mobile home concept decided)',
  ],
);
