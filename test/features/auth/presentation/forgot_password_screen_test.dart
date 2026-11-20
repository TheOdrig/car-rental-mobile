import 'package:car_rental_mobile/src/dev_gallery/cases/forgot-password/fixtures.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/auth_copy.dart';

import '../../../support/phone_harness.dart';

void main() {
  defineStateRenderTests(forgotPasswordScreen, {
    'default': [AuthCopy.forgotTitle, AuthCopy.sendResetLink],
    'invalid-email': [AuthCopy.emailInvalid],
    'submitting': [AuthCopy.sending],
    'sent': [AuthCopy.checkYourEmail, AuthCopy.sendAnotherLink],
    'rate-limited': ['Too many attempts. Please try again in 2 minutes.'],
    'error': [AuthCopy.resetEmailFailed],
  });
}
