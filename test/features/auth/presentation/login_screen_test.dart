import 'package:car_rental_mobile/src/dev_gallery/cases/login/fixtures.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/auth_copy.dart';

import '../../../support/phone_harness.dart';

void main() {
  defineStateRenderTests(loginScreen, {
    'default': [AuthCopy.loginTitle, AuthCopy.loginButton],
    'submitting': [AuthCopy.loginSubmitting],
    'invalid-credentials': [AuthCopy.invalidCredentials],
    'rate-limited': ['Too many attempts. Please try again in 45 seconds.'],
    'error': [AuthProposedCopy.loginFailure],
  });
}
