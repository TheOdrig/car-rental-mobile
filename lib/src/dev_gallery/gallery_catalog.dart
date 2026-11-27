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
  OpenQuestion(
    id: 'O-03',
    question:
        'Date-range availability search (POST /api/v1/cars/availability/'
        'search): the web has a search page and a startDate and endDate mode '
        'of the cars list, with a Total price and a discount badge per card. '
        'Rule CAT-06.',
    recommended:
        'Not in S3. Later, add an optional "Dates" filter to the car list '
        'that switches results to the availability search; the S3 list shows '
        'the daily price only.',
    blocks: [],
  ),
  OpenQuestion(
    id: 'O-04',
    question:
        'How does the car list load more cars? The web uses numbered '
        'pagination over /cars/search page and size. Rule CAT-07.',
    recommended:
        'Infinite scroll over the next page, page size 12 as on the web. '
        'The preview shows only the count text.',
    blocks: [],
  ),
  OpenQuestion(
    id: 'O-05',
    question:
        'Price filter: the web slider is fixed to 0 to 500 USD, which '
        'conflicts with CAT-02 (no hard-coded choices) and D-11 (prices in '
        'the API currency). Rule CAT-08.',
    recommended:
        'Leave the price filter out of v1; the filter-options endpoint '
        'gives no price bounds.',
    blocks: [],
  ),
  OpenQuestion(
    id: 'O-06',
    question:
        'Optional note to the administrator on the rental request (rule '
        'RNT-06). The web checkout has it (max 1000 characters) and the API '
        'RentalRequest.notes accepts it; the decisions do not mention it. '
        'Affects rental-request.',
    recommended:
        'Include it as the web does: optional, 1000 characters, shown on the '
        'rental detail as "Your Booking Note".',
    blocks: [],
  ),
  OpenQuestion(
    id: 'O-07',
    question:
        'Cancel on a Confirmed rental (rule RNT-07). The API allows '
        'cancelling REQUESTED and CONFIRMED (a Confirmed cancel releases or '
        'refunds the payment); the web offers Cancel only on Requested. '
        'Affects rental-detail and rental-list.',
    recommended:
        'Requested only in v1, as the web. Offer Confirmed together with S5, '
        'when the refund outcome has copy; the preview shows no Cancel on '
        'Confirmed.',
    blocks: [],
  ),
  OpenQuestion(
    id: 'O-08',
    question:
        'How My Rentals loads and groups rentals (rule RNT-08). The API '
        'pages /rentals/me (default size 20, maximum 100); the web loads all '
        'pages, then builds the tabs, counts and the two stat tiles on the '
        'device and paginates by 10. Affects rental-list.',
    recommended:
        'Same as the web: load every page at size 100 (sorted by createTime '
        'descending), keep the tabs, counts and stats, and show one scrolling '
        'list without a paginator.',
    blocks: [],
  ),
  OpenQuestion(
    id: 'O-09',
    question:
        'What Pay Now does before S5 exists (rule RNT-09). The web shows Pay '
        'Now on a Confirmed unpaid rental (list card and detail); the '
        'payment flow is S5. Affects rental-list and rental-detail.',
    recommended:
        'Build the S4 screens with the Pay entry hidden behind one flag and '
        'turn it on with S5; the preview shows the final layout with it on.',
    blocks: [],
  ),
  OpenQuestion(
    id: 'O-10',
    question:
        'Driver Details card on the rental detail (rule RNT-10). The web '
        'shows the own name, username and email of the signed-in user on every '
        'rental. Affects rental-detail.',
    recommended:
        'Leave it out: it repeats the own account data of the user and has no '
        'action; the Account tab (S6) owns that data.',
    blocks: [],
  ),
  OpenQuestion(
    id: 'O-11',
    question:
        'How does the app behave against the dev stub gateway and against '
        'the prod profile with Stripe test keys (rule PAY-05)? The stub '
        'returns a fake clientSecret (stub_secret_...), no publishableKey and '
        'an intent that is already AUTHORIZED; only the prod profile gives a '
        'real PaymentSheet.',
    recommended:
        'No simulated-success path in any build. Follow the web: an intent '
        'that is already AUTHORIZED or CAPTURED goes straight to the '
        'Authorized screen without a sheet (that is how the stub works); an '
        'unsecured intent with an empty or non-pk_test_ publishableKey shows '
        '"Payments are not configured". A real sheet run needs the API prod '
        'profile with Stripe test keys, run by the owner as a device check.',
    blocks: [],
  ),
  OpenQuestion(
    id: 'O-12',
    question:
        'What the pay screen says after a 409 on payment-intent. The API '
        'uses 409 INVALID_PAYMENT_STATE both for an already settled payment '
        'and for a payment closed by a cancelled rental; the web shows '
        '"Already paid" for every 409. Affects pay-rental.',
    recommended:
        'Re-read the rental after a 409 (the web also invalidates the rental '
        'query): Cancelled shows "Rental Cancelled / This rental has been '
        'cancelled."; anything else shows "Already paid". Both texts are '
        'already ported.',
    blocks: [],
  ),
  OpenQuestion(
    id: 'O-13',
    question:
        'Customer copy for cancelling a Confirmed rental (rules PAY-07, '
        'RNT-07, PAY-04). The web has none: it offers Cancel on Requested only and '
        'only the admin dialog mentions that an authorized payment is '
        'released. Affects rental-cancel-confirmed.',
    recommended:
        'Use the proposed outcome notes per payment status (hold released, '
        'nothing taken, or full refund) and the proposed failure sentence for '
        'a 402; make no claim about how long the card issuer takes to show '
        'the release, because the API gives no timing. After success show '
        'the payment card with the real outcome from GET /payment.',
    blocks: [],
  ),
  OpenQuestion(
    id: 'O-14',
    question:
        'How a user picks a profile photo (rule PRF-03). The web opens a '
        'file chooser (JPEG, PNG, GIF or WebP, up to 5 MB) and shows a toast '
        'for a refused file; a phone needs a photo picker and pubspec has no '
        'picker package. Affects profile-edit.',
    recommended:
        'System photo picker only (a new dependency such as image_picker, '
        'the owner decides it), type and 5 MB checked on the device with the '
        'web messages before upload; no camera, crop or compression in v1.',
    blocks: [],
  ),
  OpenQuestion(
    id: 'O-15',
    question:
        'Does change-password keep the Confirm New Password field (rule '
        'PRF-02)? The web has it and checks it on the device; D-08 dropped '
        'confirm-password for register only. Affects change-password.',
    recommended:
        'Keep it as on the web: the change is sensitive, each field already '
        'has a show and hide toggle and the value is never sent.',
    blocks: [],
  ),
  OpenQuestion(
    id: 'O-16',
    question:
        'What happens after a successful password change (rule PRF-02). The '
        'API also revokes every refresh token of the account and the access '
        'token lives 15 minutes (AUT-03), so the session ends by itself '
        'within 15 minutes; the web only shows the success toast. Affects '
        'change-password.',
    recommended:
        'Show the success note, then sign the user out and open Login so '
        'the end of the session is not a surprise; the one line of copy for '
        'that is decided with the owner. The preview shows the web success '
        'message only.',
    blocks: [],
  ),
  OpenQuestion(
    id: 'O-17',
    question:
        'Does the Account tab get a Payment Methods entry? The web page '
        'settings/payment is an explanation, not a feature: cards are saved '
        'by Stripe when you pay, nothing to add or manage, card details '
        'never reach our servers, how to pay a confirmed rental (Pay now, '
        'Pay again), a Go to my rentals button and a note that payments run '
        'on Stripe in test mode. The API has no saved-card endpoints. Not '
        'built.',
    recommended:
        'No entry in v1: the pay screen already carries the demo and '
        'consent notices (PAY-04). Revisit only if saved cards ever exist.',
    blocks: [],
  ),
  OpenQuestion(
    id: 'O-18',
    question:
        'How damage photos are shown (rule DMG-03). The web shows a grid of '
        'thumbnails with no viewer and no download; tiles are small on a '
        'phone. Affects damage-detail.',
    recommended:
        'Keep the two-column grid and add a full-screen viewer on tap with '
        'pinch zoom, no download and no new dependency.',
    blocks: [],
  ),
  OpenQuestion(
    id: 'O-19',
    question:
        'How the damage list loads (rule DMG-01). The API pages '
        '/damages/me (default size 20, sort by reportedAt, createTime, '
        'severity or status); the web shows numbered pages of 10. Affects '
        'damage-list.',
    recommended:
        'As My Rentals (D-19): load every page at size 100, newest first '
        '(reportedAt descending), one scrolling list without a paginator. '
        'The preview shows no paging footer.',
    blocks: [],
  ),
  OpenQuestion(
    id: 'O-20',
    question:
        'What the dispute screen does when the API refuses and after it '
        'succeeds (rule DMG-02). A 400 DAMAGE_DISPUTE_ERROR says "Cannot '
        'create dispute in current status: X" when the status moved on (the '
        'web shows that API text under "Failed to submit dispute"); the web '
        'closes its dialog and refetches after a 201. Affects '
        'damage-dispute.',
    recommended:
        'On the 400 show the web title with the API message and read the '
        'report again; on a 201 return to the detail, which reads the '
        'report again and shows the dispute card with the web success '
        'message. The preview shows a success state with a "Back to damage '
        'report" button as the stand-in.',
    blocks: [],
  ),
  OpenQuestion(
    id: 'DMG-03 and PRF-03',
    question:
        'How authenticated images load (avatars and damage photos under '
        '/api/v1/files/ need a bearer header). Catalog rows PRF-03 and '
        'DMG-03 are open decide-now (rules/open.md calls it O-03, a '
        'different question from the O-03 above). Affects account, '
        'profile-edit, damage-detail.',
    recommended:
        'Catalog default: load with an Authorization header from the '
        'secure token behind one image seam. The S6 screens already take '
        'that seam (SecureImageBuilder); the gallery fills it with local '
        'placeholders, so nothing here depends on the answer.',
    blocks: [],
  ),
];

const rootDecisions = <String, String>{
  'D-08':
      'Decision: register uses the API RegisterRequest fields only; no '
      'confirm-password in v1 (whether change-password keeps its confirm '
      'field is O-15).',
  'D-21':
      'Decision O-10: no Driver Details card on rental detail; account data '
      'lives on the Account tab (the account screen).',
  'D-04':
      'Payments go through the Stripe PaymentSheet (flutter_stripe) on the '
      'existing PaymentIntent endpoint, test mode only. A real sheet needs '
      'the API prod profile with test keys (PAY-05, O-11).',
  'D-18':
      'Decision O-07: cancel only Requested rentals in v1; Confirmed cancel '
      'with refund copy comes with S5 (rental-cancel-confirmed).',
  'D-20':
      'Decision O-09: the Pay entry is built behind one flag, off until S5; '
      'pay-rental is the screen it opens.',
  'D-06':
      'No push notifications in v1; rental status is pulled by pull-to-'
      'refresh and on app resume (RNT-05).',
  'D-15':
      'Guests may pick dates and see the price preview; sign-in is asked '
      'only at Request Rental. The request screen is reached after sign-in.',
  'D-16':
      'Date rules follow the server: start today or later (UTC), at most 30 '
      'days inclusive. The request screen keeps the server messages for the '
      'cases the picker cannot prevent.',
  'D-10':
      'The app opens on the car list without sign-in (CAT-01). A bottom '
      'navigation has Cars, Rentals and Account; Rentals and Account show a '
      'sign-in prompt for guests; sign-in is required only when starting a '
      'rental request. The signed-in Rentals tab is the S4 rental-list '
      'screen.',
  'D-11':
      'No currency conversion in v1; prices are shown in the currency the '
      'API returns (W-05). The fixtures mix USD, EUR and TRY on purpose.',
};

const previewNotes = <String>[
  'Car images: the API gives imageUrl and thumbnailUrl strings per car (the '
      'API seed uses public Unsplash URLs; the file endpoints in the '
      'inventory that need a bearer token are avatars and damage photos). '
      'This preview loads nothing and draws a placeholder; how the app '
      'loads car images is a wiring-time choice.',
  'Fixture data is synthetic and typed from contracts/backend/v1/'
      'openapi.json (PublicCarResponse, FilterOptionsResponse, '
      'CarAvailabilityCalendarDto, PricingResponse, SimilarCarDto). The '
      'fixture "today" is 2027-03-10 so the calendar is stable.',
  'The two date fields only show their value here; at implementation they '
      'open a date picker that blocks booked days.',
  'S4 fixtures are typed from contracts/backend/v1/openapi.json '
      '(RentalRequest, RentalResponse, PageResponseRentalResponse, '
      'CancelRequest, PriceAdjustment, CarSummaryResponse) with synthetic '
      'rentals; the fixture "today" is 2027-03-10. Status values: '
      'RentalStatus REQUESTED, CONFIRMED, IN_USE, RETURNED, CANCELLED; '
      'PaymentStatus and CancelledBy as in the contract.',
  'Rentals are shown in the currency the API returns (D-11); the fixtures '
      'mix USD, EUR and TRY. Dates arrive as yyyy-MM-dd and instants as '
      'ISO date-times.',
  'The Pay entry on a Confirmed rental is an S5 entry point; S5 builds the '
      'payment flow and the separate payment status call.',
  'S5 fixtures are typed from contracts/backend/v1/openapi.json '
      '(PaymentIntentResult, PaymentSummary, PaymentStatus, RentalResponse, '
      'CancelRequest) with synthetic values; no network and no Stripe SDK '
      'is used (flutter_stripe is not added yet). The fixture "today" is '
      '2027-03-10.',
  'Implementation note, not a UI decision: flutter_stripe needs Android '
      'changes at wiring time. MainActivity must extend '
      'FlutterFragmentActivity (it extends FlutterActivity now), and the '
      'activity themes LaunchTheme and NormalTheme in res/values and '
      'res/values-night must descend from Theme.AppCompat or '
      'Theme.MaterialComponents (they inherit android:Theme.Light.NoTitleBar '
      'and Theme.Black.NoTitleBar now). Those themes only paint the window '
      'while the Flutter engine starts, so the Dart theme and every screen '
      'here stay as they are; the native sheet is styled through the '
      'PaymentSheet appearance parameters. Also minSdk 21 or higher, Kotlin '
      '1.8 or higher (2.4.0 is set), Android Gradle plugin 8 or higher and '
      'the Stripe proguard rules for release builds; rebuild after the '
      'change, hot reload does not pick it up.',
  'Polling after the sheet closes follows the web: GET /payment after 1 s, '
      '2 s, then every 4 s, stopping at AUTHORIZED, CAPTURED or FAILED or '
      'after 30 s (car-rental-web entities/payment model). Leaving the '
      'screen while it is confirming is safe: Pay now calls the idempotent '
      'payment-intent endpoint, which re-reads the gateway first, so a '
      'completed authorization comes back as AUTHORIZED instead of a second '
      'payment.',
  'The dev stub reports every intent as authorized at once, so against '
      'the dev profile the pay screen reaches Authorized without the '
      'sheet (see O-11); the Android emulator reaches the API at '
      'http://10.0.2.2:8082.',
  'The PaymentSheet opens over the Ready screen and is not rendered in this '
      'gallery. While it is open, the Ready screen stays behind it with the '
      'button disabled and "Processing...".',
  'S6 fixtures are typed from contracts/backend/v1/openapi.json (UserDto, '
      'ProfileUpdateRequest, PasswordChangeRequest, AvatarUploadResponse, '
      'DamageReportDto, DamagePhotoDto, DamageDisputeRequest, '
      'DamageDisputeResponse) with synthetic people, cars and amounts; no '
      'network and no image picker. Damage statuses are REPORTED, '
      'UNDER_ASSESSMENT, ASSESSED, CHARGED, DISPUTED and RESOLVED, and only '
      'CHARGED can be disputed (API DamageStatus.canBeDisputed).',
  'The account screen replaces account_placeholder.dart in this gallery '
      'only; the app router is untouched and the guest prompt for the tab is '
      'the car-list state Account tab, guest. Log out keeps its label and '
      'callback.',
  'Avatars and damage photos need bearer headers (DMG-03, PRF-03), so the '
      'S6 screens receive an image builder and the gallery draws local '
      'placeholders (a gradient and an icon) for loaded, loading and '
      'failed images.',
  'API facts behind the S6 states: PUT /users/me/profile replaces the three '
      'fields (empty ones are cleared); the avatar limit is 5 MB of JPEG, '
      'PNG, GIF or WebP; the password change revokes every refresh token '
      '(O-16); a dispute needs a non-blank reason (the web only checks for '
      'an empty one, the screen also rejects spaces).',
  'The web settings/payment page is an explanation of how cards are '
      'handled and has no card list; it is not built (O-17).',
];

const proposedMicrocopy = <String, String>{
  'Dispute damage charge, success button (DMG-02)': 'Back to damage report',
  'Car list search field hint (F-03)': 'Search cars',
  'Login, network or server error':
      'Something went wrong. Check your connection and try again.',
  'Rental request, uncertain state title (RNT-01)':
      'We could not confirm your request',
  'Rental request, uncertain state body (RNT-01)':
      'The request may or may not have reached us. Do not send it again. '
      'Check My Rentals first: if it is listed there, it was received.',
  'Rental request, sending paused line (RNT-01)':
      'Sending is paused so the request is not created twice.',
  'Rental request success, expiry line (RNT-02)':
      'If no administrator confirms it within 24 hours, the request '
      'expires.',
  'Forgot password, finish the reset in the browser (D-07)':
      'Open the link in the email to finish resetting your password in your '
      'browser.',
  'Pay rental, sheet dismissed line (PAY-02)':
      'You closed the payment sheet before paying.',
  'Pay rental, status unreachable line (PAY-03)':
      'Your payment may have gone through. Do not pay again; refresh the '
      'status instead.',
  'Rental cancel dialog, hold released (RNT-07, O-13)':
      'Your card is not charged. The hold of EUR 145.50 on your card is '
      'released.',
  'Rental cancel dialog, not paid yet (RNT-07, O-13)':
      'No payment was taken for this rental, so there is nothing to refund.',
  'Rental cancel dialog, payment captured (RNT-07, O-13)':
      r'The payment of $356.00 was already taken. It is refunded to your '
      'card in full.',
  'Rental cancel dialog, payment error (RNT-07, O-13)':
      'The payment could not be released, so the rental was not cancelled. '
      'Try again in a moment.',
};

const themeSource =
    'Colors, radius and font follow car-rental-web src/app/globals.css '
    '(shadcn tokens, light and dark). The web font stack is Inter or Geist '
    'through next/font; neither is bundled here to avoid a new asset and a '
    'remote dependency, so the platform default font is used. Added for S3 '
    'from the same file: warning-subtle, success, and primary-subtle tokens '
    '(booked-range note, calendar dots and range highlight).';
