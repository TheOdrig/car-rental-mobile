import 'package:car_rental_mobile/src/dev_gallery/catalog_fixture_data.dart';
import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/booking_card.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_request_screen.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rentals_copy.dart';
import 'package:flutter/widgets.dart';

void _noop() {}

void _noopText(String value) {}

Widget rentalRequestBody(RentalRequestViewState state) {
  return RentalRequestScreen(
    state: state,
    onBack: _noop,
    onNotesChanged: _noopText,
    onSubmit: _noop,
    onRetry: _noop,
    onBrowseCars: _noop,
    onChooseDifferentDates: _noop,
    onOpenRentals: _noop,
    onCheckAgain: _noop,
    onViewBooking: _noop,
    onReturnHome: _noop,
  );
}

final _start = DateTime(2027, 3, 12);
final _end = DateTime(2027, 3, 15);

RentalRequestViewState _ready({
  PricePhase phase = PricePhase.ready,
  RentalSubmitPhase submit = RentalSubmitPhase.idle,
  String? errorMessage,
  String? blockedMessage,
  String notes = '',
}) {
  return RentalRequestViewState(
    car: fixtureCarDetail,
    startDate: _start,
    endDate: _end,
    pricePhase: phase,
    price: switch (phase) {
      PricePhase.ready => fixturePricePreview,
      PricePhase.failed => fixtureFallbackPrice,
      _ => null,
    },
    notes: notes,
    submit: submit,
    errorMessage: errorMessage,
    blockedMessage: blockedMessage,
    createdRentalId: 1042,
  );
}

GalleryState _state(
  String id,
  String label,
  String api,
  RentalRequestViewState state,
) {
  return GalleryState(
    id: id,
    label: label,
    api: api,
    builder: (_) => rentalRequestBody(state),
  );
}

const _postApi = 'POST /api/v1/rentals/request (RentalRequest: carId, ';

final rentalRequestScreen = GalleryScreen(
  id: 'rental-request',
  title: 'Rental request',
  slice: 'S4',
  decisionRefs: const [
    'F-05',
    'RNT-01',
    'RNT-02',
    'RNT-06',
    'CAT-05',
    'D-10',
    'D-11',
    'D-15',
    'D-16',
  ],
  states: [
    _state(
      'default',
      'Default',
      'Reached from Request Rental on car detail with /cars/101/request?'
          'start=2027-03-12&end=2027-03-15. GET /api/v1/cars/101 and GET '
          '/api/v1/pricing/preview (estimate, CAT-05). Nothing is sent until '
          'Request Rental is pressed',
      _ready(),
    ),
    _state(
      'price-loading',
      'Price loading',
      'GET /api/v1/pricing/preview in flight; Request Rental is disabled',
      _ready(phase: PricePhase.loading),
    ),
    _state(
      'price-failed',
      'Price failed',
      'Pricing preview failed with a network or 5xx error: the estimate '
          'falls back to the daily rate and says so (D-16)',
      _ready(phase: PricePhase.failed),
    ),
    _state(
      'submitting',
      'Submitting',
      '${_postApi}startDate, endDate, notes) in flight; the button and the '
          'note are locked',
      _ready(
        submit: RentalSubmitPhase.submitting,
        notes: 'I will pick the car up around noon.',
      ),
    ),
    _state(
      'success',
      'Success',
      '201 with RentalResponse (id 1042, status REQUESTED). The screen '
          'switches in place; View Booking Details opens '
          'GET /api/v1/rentals/1042',
      _ready(submit: RentalSubmitPhase.success),
    ),
    _state(
      'uncertain',
      'Uncertain (timeout)',
      'No response before the timeout, or the connection dropped after '
          'sending: the write may have been created (RNT-01). The request is '
          'never retried blindly; sending stays paused. Check again reads '
          'GET /api/v1/rentals/me and shows success if the request is there',
      _ready(submit: RentalSubmitPhase.uncertain),
    ),
    _state(
      'dates-taken',
      'Dates taken',
      '409 application/problem+json, code CAR_DATES_UNAVAILABLE (dates '
          'overlap an existing rental); also CAR_NOT_AVAILABLE with status '
          '409',
      _ready(blockedMessage: RentalsCopy.carBooked),
    ),
    _state(
      'car-unavailable',
      'Car unavailable',
      '400 code CAR_NOT_AVAILABLE (car not rentable, for example in '
          'maintenance); the text is mapped from the API message',
      _ready(
        blockedMessage:
            'This car is in maintenance and cannot be booked right now.',
      ),
    ),
    _state(
      'open-limit',
      'Open requests limit',
      '409 code OPEN_RENTAL_REQUEST_LIMIT_EXCEEDED (rental.max-open-'
          'requests-per-user, default 3)',
      _ready(errorMessage: RentalsCopy.openRequestLimit(maxOpenRequests)),
    ),
    _state(
      'too-long',
      'Too long',
      '400 code RENTAL_VALIDATION_FAILED, "Rental cannot be longer than 30 '
          'days" (rental.max-rental-days). The picker already limits this '
          '(D-16); the server rule is the backstop',
      _ready(errorMessage: RentalsCopy.tooLong(maxRentalDays)),
    ),
    _state(
      'too-far-ahead',
      'Too far ahead',
      '400 code RENTAL_VALIDATION_FAILED, "Start date cannot be more than '
          '180 days ahead" (rental.max-lead-days)',
      _ready(errorMessage: RentalsCopy.tooFarAhead(maxLeadDays)),
    ),
    _state(
      'start-in-past',
      'Start in the past',
      '400 code RENTAL_VALIDATION_FAILED, "Start date cannot be in the '
          'past"; the web shows the API text as sent',
      _ready(errorMessage: RentalsCopy.startInPast),
    ),
    _state(
      'end-before-start',
      'End before start',
      '400 code RENTAL_VALIDATION_FAILED, "End date must be after start '
          'date"',
      _ready(errorMessage: RentalsCopy.endBeforeStart),
    ),
    _state(
      'rate-limited',
      'Rate limited',
      '429 with Retry-After 45 seconds',
      _ready(errorMessage: RentalsCopy.rateLimited(45)),
    ),
    _state(
      'error',
      'Server error',
      '500 or another response without a mapped code; the request was '
          'answered, so it can be sent again',
      _ready(errorMessage: RentalsProposedCopy.genericError),
    ),
    _state(
      'loading',
      'Car loading',
      'GET /api/v1/cars/101 in flight',
      const RentalRequestViewState(status: RentalRequestStatus.loading),
    ),
    _state(
      'load-error',
      'Car load error',
      'GET /api/v1/cars/101 failed with a network or 5xx error',
      const RentalRequestViewState(status: RentalRequestStatus.loadFailed),
    ),
    _state(
      'not-found',
      'Car not found',
      'GET /api/v1/cars/101 returned 404',
      const RentalRequestViewState(status: RentalRequestStatus.carNotFound),
    ),
    _state(
      'missing-dates',
      'Missing dates',
      'The route has no start or end query value (deep link)',
      const RentalRequestViewState(status: RentalRequestStatus.missingDates),
    ),
    _state(
      'invalid-dates',
      'Invalid dates',
      'The route dates fail the date rules (past start, end not after '
          'start, longer than 30 days, more than 180 days ahead)',
      const RentalRequestViewState(
        status: RentalRequestStatus.invalidDates,
        invalidDatesMessage: RentalsCopy.startInPast,
      ),
    ),
  ],
  groups: const [
    ElementGroup(
      name:
          'Page title "Checkout" and the "How this works" card with its three '
          'steps',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/app/(public)/checkout/page.tsx; '
          'src/features/book-car/ui/checkout/checkout-form.tsx',
    ),
    ElementGroup(
      name:
          'Booking summary: car name, transmission and fuel chips, Start Date '
          'and End Date, "Car Rental (N days)", Price adjustments, "Estimated '
          'total", save badge, "Charged in ..." note, fallback note when '
          'pricing fails',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/book-car/ui/checkout/booking-summary.tsx; '
          'same copy as the approved car-detail price preview (CAT-05, D-11)',
    ),
    ElementGroup(
      name:
          'Notes for the administrator: "Optional", placeholder, n/1000 '
          'counter, help line',
      provenance: Provenance.verified,
      source:
          'car-rental-web checkout-form.tsx (NOTES_MAX_LENGTH 1000); API '
          'RentalRequest.notes maxLength 1000. Whether v1 includes the field '
          'is open question O-06 (RNT-06)',
    ),
    ElementGroup(
      name:
          '"Request Rental" button, "Processing..." while sending, the '
          'no-payment note under it',
      provenance: Provenance.verified,
      source: 'car-rental-web booking-summary.tsx',
    ),
    ElementGroup(
      name:
          'Error texts: dates taken, car unavailable, open requests limit, '
          'too long, too far ahead, end before start, start in the past, '
          'rate limit',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/entities/rental/lib/rental-errors.ts '
          '(getRentalRequestErrorMessage), rental-rules.ts, '
          'src/shared/api/error.ts rateLimitMessage; codes from API '
          'ErrorCode and RentalBookingService',
    ),
    ElementGroup(
      name:
          'Route states: Missing Booking Information, Invalid Rental Dates, '
          'Could not load the car, Car Not Found',
      provenance: Provenance.verified,
      source: 'car-rental-web checkout/page.tsx and checkout-form.tsx',
    ),
    ElementGroup(
      name:
          'Success: "Booking requested", subtitle, Booking Reference (CR-'
          '000123 form), Booking Details (Vehicle, Rental Period), "What\'s '
          'Next?" two bullets, View Booking Details, Return to Home',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/book-car/ui/booking-success.tsx '
          '(the web shows it on /booking/success; mobile shows it in place)',
    ),
    ElementGroup(
      name:
          'Uncertain state: title, body, "Sending is paused" line, '
          'Check again button, My Rentals button',
      provenance: Provenance.proposed,
      source:
          'RNT-01 decides the behaviour (never retry blindly); the web has '
          'no copy for it, so the text is PROPOSED microcopy; "My Rentals" '
          'is the web label',
    ),
    ElementGroup(
      name: '24-hour expiry line on success',
      provenance: Provenance.proposed,
      source:
          'RNT-02 decides the 24 hours (API rental.request-expiry-hours); '
          'the web success page does not say it, so the sentence is PROPOSED',
    ),
    ElementGroup(
      name:
          'Layout: card order (summary, notes, how it works), full-width '
          'button, in-place success, scroll behaviour',
      provenance: Provenance.proposed,
      source: 'Presentation detail not fixed by a decision',
    ),
  ],
  notRendered: const [
    'Breadcrumb Select Car > Details > Checkout (web only)',
    'Date pickers: dates arrive from car detail (D-15, D-16); a change goes '
        'back through "Choose Different Dates"',
    'Currency conversion note and picker (D-11, W-05)',
    'Web booking failure page (BookingFailure): errors show on the form',
    'PAYLOAD_TOO_LARGE message: the note is capped at 1000 characters, so '
        'the request cannot exceed the size limit',
    'The third What\'s Next bullet (vehicle inspection before departure) is '
        'not part of the mobile scope',
  ],
);
