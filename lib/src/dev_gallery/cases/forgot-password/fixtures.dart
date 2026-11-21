import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/auth_copy.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/forgot_password_screen.dart';
import 'package:flutter/widgets.dart';

void _noop() {}

void _noopSubmit(String email) {}

Widget _screen(ForgotPasswordViewState state, {String email = ''}) {
  return ForgotPasswordScreen(
    state: state,
    onSubmit: _noopSubmit,
    onSendAnother: _noop,
    onBackToLogin: _noop,
    onDismissError: _noop,
    initialEmail: email,
  );
}

const _email = 'jane.doe@example.com';

final forgotPasswordScreen = GalleryScreen(
  id: 'forgot-password',
  title: 'Forgot password',
  decisionRefs: const ['F-02', 'AUT-05', 'D-02', 'D-07', 'AUT-08'],
  states: [
    GalleryState(
      id: 'default',
      label: 'Default',
      api: 'POST /api/v1/auth/forgot-password with email',
      builder: (_) => _screen(const ForgotPasswordViewState()),
    ),
    GalleryState(
      id: 'invalid-email',
      label: 'Invalid email',
      api: 'Checked on the device before sending',
      builder: (_) => _screen(
        const ForgotPasswordViewState(emailError: AuthCopy.emailInvalid),
        email: 'jane.doe@',
      ),
    ),
    GalleryState(
      id: 'submitting',
      label: 'Submitting',
      api: 'Request in flight; field and button disabled',
      builder: (_) => _screen(
        const ForgotPasswordViewState(status: ForgotPasswordStatus.submitting),
        email: _email,
      ),
    ),
    GalleryState(
      id: 'sent',
      label: 'Sent confirmation',
      api:
          '200 {"message": "If the email exists, a password reset link has '
          'been sent"} for known and unknown addresses alike, so the screen '
          'never reveals whether an account exists; link valid 1 hour',
      builder: (_) => _screen(
        const ForgotPasswordViewState(
          status: ForgotPasswordStatus.sent,
          sentTo: _email,
        ),
        email: _email,
      ),
    ),
    GalleryState(
      id: 'rate-limited',
      label: 'Rate limited (429)',
      api:
          '429 application/problem+json, code RATE_LIMIT_EXCEEDED, '
          'details.retryAfterSeconds 120',
      builder: (_) => _screen(
        const ForgotPasswordViewState(
          status: ForgotPasswordStatus.rateLimited,
          retryAfterSeconds: 120,
        ),
        email: _email,
      ),
    ),
    GalleryState(
      id: 'error',
      label: 'Error',
      api: 'No response, timeout or 5xx application/problem+json',
      builder: (_) => _screen(
        const ForgotPasswordViewState(status: ForgotPasswordStatus.failure),
        email: _email,
      ),
    ),
  ],
  groups: const [
    ElementGroup(
      name: 'Heading and subtitle, Back to login prompt',
      provenance: Provenance.verified,
      source: 'car-rental-web src/app/(auth)/forgot-password/page.tsx',
    ),
    ElementGroup(
      name: 'Email label, placeholder, Send Reset Link, Sending label',
      provenance: Provenance.verified,
      source: 'car-rental-web src/features/auth/ui/forgot-password-form.tsx',
    ),
    ElementGroup(
      name: 'Check your email confirmation, expiry note, Send another link',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/auth/ui/forgot-password-form.tsx; '
          'expiry matches car-rental-api PasswordResetServiceImpl '
          '(token-expiry-hours 1)',
    ),
    ElementGroup(
      name: 'Always-success confirmation (no account enumeration)',
      provenance: Provenance.verified,
      source: 'car-rental-api auth/web/AuthController.java forgotPassword',
    ),
    ElementGroup(
      name: 'Validation messages',
      provenance: Provenance.verified,
      source: 'car-rental-web src/features/auth/ui/forgot-password-form.tsx',
    ),
    ElementGroup(
      name: 'Rate-limited message',
      provenance: Provenance.verified,
      source: 'car-rental-web src/shared/api/error.ts rateLimitMessage',
    ),
    ElementGroup(
      name: 'Error banner text (title only)',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/auth/api/use-password-reset.ts '
          '(toast title; its dynamic description is not shown)',
    ),
    ElementGroup(
      name: 'Note to finish the reset in the browser (default and sent)',
      provenance: Provenance.proposed,
      source:
          'Decision D-07 and AUT-08 fix the behavior; the sentence is '
          'proposed microcopy',
    ),
    ElementGroup(
      name: 'Layout, spacing, banner and card placement',
      provenance: Provenance.proposed,
      source: 'Presentation detail not fixed by a decision',
    ),
  ],
  status: 'implemented',
  slice: 'S2',
);
