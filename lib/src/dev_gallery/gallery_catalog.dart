import 'package:car_rental_mobile/src/dev_gallery/cases/car-detail/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/car-filters/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/car-list/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/forgot-password/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/login/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/register/fixtures.dart';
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
];

const rootDecisions = <String, String>{
  'D-10':
      'The app opens on the car list without sign-in (CAT-01). A bottom '
      'navigation has Cars, Rentals and Account; Rentals and Account show a '
      'sign-in prompt for guests; sign-in is required only when starting a '
      'rental request. Rentals tab content is S4 and not in this preview.',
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
];

const proposedMicrocopy = <String, String>{
  'Car list search field hint (F-03)': 'Search cars',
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
    'remote dependency, so the platform default font is used. Added for S3 '
    'from the same file: warning-subtle, success, and primary-subtle tokens '
    '(booked-range note, calendar dots and range highlight).';
