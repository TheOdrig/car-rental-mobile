import 'package:car_rental_mobile/src/dev_gallery/cases/account/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/car-detail/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/car-filters/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/car-list/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/change-password/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/damage-detail/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/damage-dispute/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/damage-list/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/forgot-password/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/login/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/pay-rental/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/profile-edit/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/register/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/rental-cancel-confirmed/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/rental-detail-payment/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/rental-detail/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/rental-list/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/rental-request/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';

const previewSha = String.fromEnvironment(
  'PREVIEW_SHA',
  defaultValue: 'unknown',
);

final galleryScreens = <GalleryScreen>[
  carListScreen,
  carFiltersScreen,
  carDetailScreen,
  loginScreen,
  registerScreen,
  forgotPasswordScreen,
  rentalRequestScreen,
  rentalListScreen,
  rentalDetailScreen,
  payRentalScreen,
  rentalDetailPaymentScreen,
  rentalCancelConfirmedScreen,
  accountScreen,
  profileEditScreen,
  changePasswordScreen,
  damageListScreen,
  damageDetailScreen,
  damageDisputeScreen,
];

const galleryAreas = <String>[
  'Auth',
  'Catalog',
  'Rentals',
  'Payments',
  'Profile',
  'Damages',
];

const galleryNotes = <String>[
  'Fixture data is synthetic and typed from contracts/backend/v1/'
      'openapi.json. The fixture "today" is 2027-03-10 so calendars and '
      'rental dates are stable.',
  'Car images: the API gives imageUrl and thumbnailUrl strings per car. The '
      'gallery loads nothing and draws a placeholder. Avatars and damage '
      'photos need bearer headers, so those screens receive an image builder '
      'and the gallery draws local placeholders for loaded, loading and '
      'failed images.',
  'Prices are shown in the currency the API returns; the fixtures mix USD, '
      'EUR and TRY. Dates arrive as yyyy-MM-dd and instants as ISO '
      'date-times.',
  'The PaymentSheet opens over the Ready screen and is not rendered in this '
      'gallery. While it is open, the Ready screen stays behind it with the '
      'button disabled and "Processing...".',
  'The dev stub reports every intent as authorized at once, so against the '
      'dev profile the pay screen reaches Authorized without the sheet. The '
      'Android emulator reaches the API at http://10.0.2.2:8082.',
  'Payment polling after the sheet closes follows the web: GET /payment '
      'after 1 s, 2 s, then every 4 s, stopping at AUTHORIZED, CAPTURED or '
      'FAILED or after 30 s. Leaving the screen while it is confirming is '
      'safe: Pay now calls the idempotent payment-intent endpoint, which '
      're-reads the gateway first.',
  'Damage statuses are REPORTED, UNDER_ASSESSMENT, ASSESSED, CHARGED, '
      'DISPUTED and RESOLVED, and only CHARGED can be disputed '
      '(DamageStatus.canBeDisputed). A dispute needs a non-blank reason; the '
      'web only checks for an empty one, the screen also rejects spaces.',
  'Profile API facts: PUT /users/me/profile replaces the three fields '
      '(empty ones are cleared); the avatar limit is 5 MB of JPEG, PNG, GIF '
      'or WebP; a password change revokes every refresh token.',
  'The web settings/payment page explains how cards are handled and has no '
      'card list, so the app has no Payment Methods entry.',
];

const proposedMicrocopy = <String, String>{
  'Dispute damage charge, success button': 'Back to damage report',
  'Car list search field hint': 'Search cars',
  'Login, network or server error':
      'Something went wrong. Check your connection and try again.',
  'Rental request, uncertain state title': 'We could not confirm your request',
  'Rental request, uncertain state body':
      'The request may or may not have reached us. Do not send it again. '
      'Check My Rentals first: if it is listed there, it was received.',
  'Rental request, sending paused line':
      'Sending is paused so the request is not created twice.',
  'Rental request success, expiry line':
      'If no administrator confirms it within 24 hours, the request '
      'expires.',
  'Forgot password, finish the reset in the browser':
      'Open the link in the email to finish resetting your password in your '
      'browser.',
  'Pay rental, sheet dismissed line':
      'You closed the payment sheet before paying.',
  'Pay rental, status unreachable line':
      'Your payment may have gone through. Do not pay again; refresh the '
      'status instead.',
  'Rental cancel dialog, hold released':
      'Your card is not charged. The hold of EUR 145.50 on your card is '
      'released.',
  'Rental cancel dialog, not paid yet':
      'No payment was taken for this rental, so there is nothing to refund.',
  'Rental cancel dialog, payment captured':
      r'The payment of $356.00 was already taken. It is refunded to your '
      'card in full.',
  'Rental cancel dialog, payment error':
      'The payment could not be released, so the rental was not cancelled. '
      'Try again in a moment.',
};

const themeSource =
    'Colors, radius and font follow car-rental-web src/app/globals.css '
    '(shadcn tokens, light and dark), with warning-subtle, success and '
    'primary-subtle tokens from the same file for the booked-range note and '
    'the calendar. The web font stack is Inter or Geist through next/font; '
    'neither is bundled here, so the platform default font is used.';
