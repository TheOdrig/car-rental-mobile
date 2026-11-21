import 'package:car_rental_mobile/src/dev_gallery/cases/forgot-password/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/login/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/register/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';

const previewSha = String.fromEnvironment(
  'PREVIEW_SHA',
  defaultValue: 'unknown',
);

final galleryScreens = <GalleryScreen>[
  loginScreen,
  registerScreen,
  forgotPasswordScreen,
];

const blockedResetPassword = BlockedScreen(
  id: 'reset-password',
  title: 'Reset password',
  decisionRefs: ['F-02', 'AUT-05', 'O-02'],
  openDecisionId: 'O-02',
  question:
      'How does a user reach reset-password on mobile? The API emails a '
      'link to the web reset page, APP_BASE_URL + /reset-password?token=...',
  recommended:
      'The email link stays on the web reset page; mobile only offers '
      'forgot-password and a "reset in the browser" note, no deep link in v1.',
);

const openQuestions = <OpenQuestion>[
  OpenQuestion(
    id: 'O-02',
    question: 'How does a user reach reset-password on mobile?',
    recommended:
        'Keep the link on the web reset page; mobile offers forgot-password '
        'and a "reset in the browser" note, no deep link in v1.',
    blocks: ['reset-password'],
  ),
];

const proposedMicrocopy = <String, String>{
  'Login, network or server error':
      'Something went wrong. Check your connection and try again.',
  'Forgot password, finish the reset in the browser (D-07)':
      'Open the link in the email to finish resetting your password in your '
      'browser.',
};

const themeSource =
    'Colors, radius and font follow car-rental-web src/app/globals.css '
    '(shadcn tokens, light and dark). The web font stack is Inter or Geist '
    'through next/font; neither is bundled here to avoid a new asset and a '
    'remote dependency, so the platform default font is used.';
