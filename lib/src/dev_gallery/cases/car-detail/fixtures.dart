import 'package:car_rental_mobile/src/dev_gallery/catalog_fixture_data.dart';
import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/booking_card.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/car_detail_screen.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_copy.dart';
import 'package:flutter/widgets.dart';

void _noop() {}

void _noopMonth(String month) {}

void _noopId(int id) {}

Widget carDetailBody(CarDetailViewState state) {
  return CarDetailScreen(
    state: state,
    onBack: _noop,
    onRetry: _noop,
    onBrowseCars: _noop,
    onMonthChange: _noopMonth,
    onPickStart: _noop,
    onPickEnd: _noop,
    onLogin: _noop,
    onRequestRental: _noop,
    onOpenSimilar: _noopId,
  );
}

final _start = DateTime(2027, 3, 12);
final _end = DateTime(2027, 3, 15);

CarDetailViewState _ready({
  bool signedIn = false,
  DateTime? start,
  DateTime? end,
  PricePhase phase = PricePhase.none,
  String? rangeError,
}) {
  return CarDetailViewState(
    today: fixtureToday,
    car: fixtureCarDetail,
    calendar: fixtureCalendar(),
    startDate: start,
    endDate: end,
    rangeError: rangeError,
    pricePhase: phase,
    price: switch (phase) {
      PricePhase.ready => fixturePricePreview,
      PricePhase.failed => fixtureFallbackPrice,
      _ => null,
    },
    similar: fixtureSimilar,
    signedIn: signedIn,
  );
}

final carDetailScreen = GalleryScreen(
  id: 'car-detail',
  title: 'Car detail',
  decisionRefs: const ['F-04', 'CAT-03', 'CAT-04', 'CAT-05', 'D-10', 'D-11'],
  states: [
    GalleryState(
      id: 'default',
      label: 'Default (guest)',
      api:
          'GET /api/v1/cars/101 (PublicCarResponse), GET '
          '/api/v1/cars/101/availability/calendar, GET '
          '/api/v1/cars/101/similar. No dates chosen yet; a guest sees the '
          'sign-in prompt at the action (D-10)',
      builder: (_) => carDetailBody(_ready()),
    ),
    GalleryState(
      id: 'dates-selected',
      label: 'Dates selected, price preview',
      api:
          'GET /api/v1/pricing/preview?carId=101&startDate=2027-03-12'
          '&endDate=2027-03-15 returns PricingResponse (display only, '
          'CAT-05). Guest action',
      builder: (_) => carDetailBody(
        _ready(start: _start, end: _end, phase: PricePhase.ready),
      ),
    ),
    GalleryState(
      id: 'range-unavailable',
      label: 'Unavailable dates in range',
      api:
          'Calendar days 2027-03-16 to 2027-03-19 are UNAVAILABLE inside the '
          'chosen range 2027-03-14 to 2027-03-18; no price request is made',
      builder: (_) => carDetailBody(
        _ready(
          start: DateTime(2027, 3, 14),
          end: DateTime(2027, 3, 18),
          phase: PricePhase.ready,
          rangeError: CatalogCopy.carBooked,
        ),
      ),
    ),
    GalleryState(
      id: 'signed-in',
      label: 'Signed in, request action',
      api:
          'Same data as dates-selected. The action leads to the rental '
          'request (S4); only the entry point is shown here',
      builder: (_) => carDetailBody(
        _ready(
          signedIn: true,
          start: _start,
          end: _end,
          phase: PricePhase.ready,
        ),
      ),
    ),
    GalleryState(
      id: 'price-loading',
      label: 'Price loading',
      api: 'pricing/preview request in flight',
      builder: (_) => carDetailBody(
        _ready(start: _start, end: _end, phase: PricePhase.loading),
      ),
    ),
    GalleryState(
      id: 'price-failed',
      label: 'Price preview failed',
      api:
          'pricing/preview failed; the estimate is the daily rate times the '
          'days',
      builder: (_) => carDetailBody(
        _ready(start: _start, end: _end, phase: PricePhase.failed),
      ),
    ),
    GalleryState(
      id: 'car-unavailable',
      label: 'Car not bookable',
      api:
          'carStatusType MAINTENANCE and the calendar returns carBlocked '
          'true with a blockReason',
      builder: (_) => carDetailBody(
        CarDetailViewState(
          today: fixtureToday,
          car: fixtureCarDetailMaintenance,
          calendar: fixtureCalendarBlocked,
          similar: fixtureSimilar,
        ),
      ),
    ),
    GalleryState(
      id: 'loading',
      label: 'Loading',
      api: 'GET /api/v1/cars/101 in flight',
      builder: (_) => carDetailBody(
        CarDetailViewState(
          today: fixtureToday,
          status: CarDetailStatus.loading,
        ),
      ),
    ),
    GalleryState(
      id: 'not-found',
      label: 'Not found',
      api: '404 application/problem+json from GET /api/v1/cars/{id}',
      builder: (_) => carDetailBody(
        CarDetailViewState(
          today: fixtureToday,
          status: CarDetailStatus.notFound,
        ),
      ),
    ),
    GalleryState(
      id: 'error',
      label: 'Error',
      api: 'No response, timeout or 5xx application/problem+json',
      builder: (_) => carDetailBody(
        CarDetailViewState(
          today: fixtureToday,
          status: CarDetailStatus.failure,
        ),
      ),
    ),
  ],
  groups: const [
    ElementGroup(
      name:
          'Name, year, price and "/day", image alt text, "Specifications" '
          'with Fuel, Transmission, Seats, Mileage, Color, Year, '
          '"Description"',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/entities/car/ui/car-detail.tsx; API '
          'PublicCarResponse',
    ),
    ElementGroup(
      name:
          'Availability card: month title, legend, Previous and Next '
          'month, month limit note, blocked reason, day statuses',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/entities/car/ui/car-detail.tsx '
          'AvailabilityCalendar and src/entities/car/lib/status-messages.ts; '
          'API CarAvailabilityCalendarDto',
    ),
    ElementGroup(
      name:
          '"Book This Car" card, Start Date, End Date, "Select date", '
          '"Request Rental" and its note',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/widgets/car-booking-card/ui/'
          'car-booking-card.tsx; src/features/manage-rentals/ui/'
          'rental-form.tsx',
    ),
    ElementGroup(
      name:
          'Guest action: "Please log in to book this car" and "Log In to '
          'Book"; sign-in only when starting a request',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/widgets/car-booking-card/ui/'
          'car-booking-card.tsx; D-10',
    ),
    ElementGroup(
      name: 'Booked-range message and not-bookable messages',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/entities/rental/lib/rental-errors.ts '
          'CAR_BOOKED_MESSAGE; src/entities/car/lib/status-messages.ts',
    ),
    ElementGroup(
      name:
          'Price preview: "Car Rental (N days)", "Price adjustments", '
          '"Estimated total", "Save", "Charged in USD. Estimated, final '
          'price on review." and the pricing-unavailable variant',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/book-car/ui/checkout/'
          'booking-summary.tsx; API PricingResponse; CAT-05, D-11',
    ),
    ElementGroup(
      name:
          '"Similar Vehicles" with reason badge, name, year and body type, '
          'price per day; hidden when empty',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/entities/car/ui/similar-cars-section.tsx and '
          'similar-car-card.tsx; API SimilarCarDto; CAT-03',
    ),
    ElementGroup(
      name: 'Not found and error states',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/app/cars/[id]/not-found.tsx and '
          'src/app/cars/error.tsx',
    ),
    ElementGroup(
      name:
          'Two date fields for the range, opening a date picker at '
          'implementation; guests may pick dates and see the price',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/manage-rentals/ui/rental-form.tsx; '
          'F-04 and the S3 brief: sign-in is needed only at the action (D-10)',
    ),
    ElementGroup(
      name:
          'Section order (availability above the booking card), image '
          'area, selected-range highlight on the calendar, spec grid',
      provenance: Provenance.proposed,
      source: 'Presentation detail not fixed by a decision',
    ),
  ],
  notRendered: const [
    'Rental validation messages other than the booked range (start in the '
        'past, longer than 30 days; S4 request rules)',
    'Converted-price notes (W-05)',
    'Go home button of the web error page (the app has a bottom '
        'navigation)',
  ],
);
