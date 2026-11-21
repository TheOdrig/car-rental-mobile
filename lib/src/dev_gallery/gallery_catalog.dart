import 'package:car_rental_mobile/src/dev_gallery/cases/car-detail/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/car-filters/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/car-list/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/forgot-password/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/login/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/register/fixtures.dart';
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
];

const rootDecisions = <String, String>{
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
];

const proposedMicrocopy = <String, String>{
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
};

const themeSource =
    'Colors, radius and font follow car-rental-web src/app/globals.css '
    '(shadcn tokens, light and dark). The web font stack is Inter or Geist '
    'through next/font; neither is bundled here to avoid a new asset and a '
    'remote dependency, so the platform default font is used. Added for S3 '
    'from the same file: warning-subtle, success, and primary-subtle tokens '
    '(booked-range note, calendar dots and range highlight).';
