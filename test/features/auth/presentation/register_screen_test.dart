import 'package:car_rental_mobile/src/dev_gallery/cases/register/fixtures.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/auth_copy.dart';

import '../../../support/phone_harness.dart';

void main() {
  defineStateRenderTests(registerScreen, {
    'default': [AuthCopy.registerTitle, AuthCopy.registerButton],
    'validation-errors': [
      AuthCopy.usernameTooShort,
      AuthCopy.emailInvalid,
      AuthCopy.passwordTooShort,
    ],
    'conflict': [AuthCopy.userAlreadyExists],
    'submitting': [AuthCopy.registerSubmitting],
    'error': [AuthCopy.registerFailed],
  });
}
