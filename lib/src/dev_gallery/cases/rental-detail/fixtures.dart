import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:car_rental_mobile/src/dev_gallery/rental_fixture_data.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_cancel_dialog.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_detail_screen.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rentals_copy.dart';
import 'package:flutter/widgets.dart';

void _noop() {}

void _noopId(int id) {}

Widget rentalDetailBody(RentalDetailViewState state) {
  return RentalDetailScreen(
    state: state,
    onBack: _noop,
    onRetry: _noop,
    onOpenRentals: _noop,
    onBrowseCars: _noop,
    onCancel: _noop,
    onKeepRental: _noop,
    onConfirmCancel: _noop,
    onPay: _noop,
    onOpenCar: _noopId,
  );
}

RentalDetailViewState _of(Rental rental, {CancelDialogState? dialog}) {
  return RentalDetailViewState(
    today: rentalFixtureToday,
    rental: rental,
    cancelDialog: dialog,
  );
}

GalleryState _state(
  String id,
  String label,
  String api,
  RentalDetailViewState state,
) {
  return GalleryState(
    id: id,
    label: label,
    api: api,
    builder: (_) => rentalDetailBody(state),
  );
}

CancelDialogState _dialog(CancelDialogPhase phase, {String? error}) {
  return CancelDialogState(
    rental: rentalRequested,
    variant: CancelDialogVariant.detail,
    phase: phase,
    errorMessage: error,
  );
}

final rentalDetailScreen = GalleryScreen(
  id: 'rental-detail',
  title: 'Rental detail',
  slice: 'S4',
  decisionRefs: const [
    'F-06',
    'RNT-02',
    'RNT-03',
    'RNT-04',
    'RNT-05',
    'RNT-07',
    'RNT-09',
    'RNT-10',
    'D-11',
  ],
  states: [
    _state(
      'requested',
      'Requested',
      'GET /api/v1/rentals/1042, RentalResponse with status REQUESTED, '
          'notes, priceAdjustments, originalPrice and totalSavings. Cancel '
          'is offered (RentalStatus.canCancel in the API)',
      _of(rentalRequested),
    ),
    _state(
      'confirmed-pay',
      'Confirmed, pay now',
      'status CONFIRMED, paymentStatus absent, paymentOpensOn in the past, '
          'paymentDueBy set. Pay now belongs to S5 (PAY-01); its behaviour '
          'before S5 is open question O-09',
      _of(rentalConfirmedPayable),
    ),
    _state(
      'confirmed-pay-later',
      'Confirmed, pay later',
      'status CONFIRMED with paymentOpensOn in the future: Pay now is '
          'disabled and the opening date is shown',
      _of(rentalConfirmedLater),
    ),
    _state(
      'confirmed-authorized',
      'Confirmed, authorized',
      'status CONFIRMED with paymentStatus AUTHORIZED: "Payment '
          'authorized", no Pay entry (PAY-04)',
      _of(rentalConfirmedAuthorized),
    ),
    _state(
      'in-use',
      'In use',
      'status IN_USE with pickedUpAt, pickupNotes and paymentStatus '
          'CAPTURED; no cancel (the API ends it only through the return '
          'flow)',
      _of(rentalInUse),
    ),
    _state(
      'returned',
      'Returned',
      'status RETURNED with returnedAt, returnNotes and paymentStatus '
          'CAPTURED',
      _of(rentalReturned),
    ),
    _state(
      'cancelled',
      'Cancelled by you',
      'status CANCELLED, cancelledBy CUSTOMER, cancellationReason',
      _of(rentalCancelledByCustomer),
    ),
    _state(
      'cancelled-system',
      'Cancelled automatically',
      'status CANCELLED, cancelledBy SYSTEM (payment not completed), no '
          'reason',
      _of(rentalCancelledBySystem),
    ),
    _state(
      'cancel-confirm',
      'Cancel confirm',
      'Cancel opens the confirmation (RNT-04); '
          'POST /api/v1/rentals/1042/cancel runs only after Cancel Rental. '
          'The optional reason field of the API (max 500) is not asked, as '
          'on the web',
      _of(rentalRequested, dialog: _dialog(CancelDialogPhase.confirm)),
    ),
    _state(
      'cancelling',
      'Cancelling',
      'POST /api/v1/rentals/1042/cancel in flight; both buttons are locked',
      _of(rentalRequested, dialog: _dialog(CancelDialogPhase.cancelling)),
    ),
    _state(
      'cancel-failed',
      'Cancel failed',
      '400 code RENTAL_CANCEL_NOT_ALLOWED (the rental left REQUESTED or '
          'CONFIRMED meanwhile). Other failures show the API text or '
          '"Failed to cancel rental"; 429 shows the rate-limit text. The '
          'dialog stays open and the outcome is shown as it really is',
      _of(
        rentalRequested,
        dialog: _dialog(
          CancelDialogPhase.failed,
          error: RentalsCopy.cancelNotAllowed,
        ),
      ),
    ),
    GalleryState(
      id: 'loading',
      label: 'Loading',
      api: 'GET /api/v1/rentals/1042 in flight',
      builder: (_) => rentalDetailBody(
        RentalDetailViewState(
          today: rentalFixtureToday,
          status: RentalDetailStatus.loading,
        ),
      ),
    ),
    GalleryState(
      id: 'not-found',
      label: 'Not found',
      api:
          '404 (the rental does not exist or belongs to another account; the '
          'API answers 404 for both)',
      builder: (_) => rentalDetailBody(
        RentalDetailViewState(
          today: rentalFixtureToday,
          status: RentalDetailStatus.notFound,
        ),
      ),
    ),
    GalleryState(
      id: 'error',
      label: 'Error',
      api: 'No response, timeout or 5xx',
      builder: (_) => rentalDetailBody(
        RentalDetailViewState(
          today: rentalFixtureToday,
          status: RentalDetailStatus.failure,
        ),
      ),
    ),
  ],
  groups: const [
    ElementGroup(
      name:
          'Heading "Rental CR-000123", status badge, "Booked on ...", '
          'cancelled-by line and reason',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/manage-rentals/ui/rental-detail/'
          'rental-detail.tsx; the breadcrumb label "Rentals" '
          'src/widgets/rental-detail/ui/rental-detail-content.tsx',
    ),
    ElementGroup(
      name: 'Cancel button, shown only for Requested',
      provenance: Provenance.verified,
      source:
          'car-rental-web rental-detail.tsx (canCancel = status REQUESTED). '
          'The API also allows CONFIRMED (RentalStatus.canCancel, '
          'RentalLifecycleService.cancelRental refunds an authorized '
          'payment); offering it on Confirmed is open question O-07 '
          '(RNT-07)',
    ),
    ElementGroup(
      name:
          'Cancel Rental dialog: title, text, Keep Rental, Cancel Rental, '
          '"Cancelling..."',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/manage-rentals/ui/rental-detail/'
          'cancel-rental-dialog.tsx (RNT-04)',
    ),
    ElementGroup(
      name:
          'Cancel failure text "This rental can no longer be cancelled '
          'online. ..." under the title "Failed to cancel rental"',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/entities/rental/lib/rental-errors.ts '
          'getRentalCancelErrorMessage; src/shared/lib/toast.ts. The web '
          'shows a toast; placing it inside the open dialog is PROPOSED '
          'presentation',
    ),
    ElementGroup(
      name:
          'Payment card: "Paid" or "Payment authorized", "Pay by ...", Pay '
          'now, disabled Pay now with "Payment opens on ..."',
      provenance: Provenance.verified,
      source:
          'car-rental-web rental-detail.tsx and src/entities/rental/ui/'
          'rental-payment-note.tsx; fields paymentStatus, paymentDueBy, '
          'paymentOpensOn of RentalResponse. Entry point only: the payment '
          'details call GET /rentals/{id}/payment and the Pay flow are S5 '
          '(PAY-01, PAY-03)',
    ),
    ElementGroup(
      name: 'Vehicle Details: image, name, licence plate',
      provenance: Provenance.verified,
      source: 'car-rental-web vehicle-details-card.tsx; API CarSummaryResponse',
    ),
    ElementGroup(
      name:
          'Notes: Your Booking Note, Approval Note, Pickup Note, Return '
          'Note',
      provenance: Provenance.verified,
      source: 'car-rental-web rental-notes-card.tsx; API RentalResponse',
    ),
    ElementGroup(
      name:
          'Rental Period: N DAYS, Pick-up, Return or Returned, "Booked '
          'until ..."',
      provenance: Provenance.verified,
      source: 'car-rental-web rental-period-card.tsx',
    ),
    ElementGroup(
      name:
          'Payment Summary: Daily rate, rounding note, Duration, Subtotal, '
          'price adjustments, Savings, Total, as the API returns them',
      provenance: Provenance.verified,
      source:
          'car-rental-web payment-summary-card.tsx; API RentalResponse '
          '(dailyPrice, days, originalPrice, priceAdjustments, '
          'totalSavings, totalPrice, currency; no conversion, D-11)',
    ),
    ElementGroup(
      name: 'Status Timeline: four steps, Rental Cancelled box',
      provenance: Provenance.verified,
      source:
          'car-rental-web rental-timeline.tsx; times from confirmedAt, '
          'pickedUpAt, returnedAt',
    ),
    ElementGroup(
      name: 'Loading, "Failed to load the rental", Page Not Found',
      provenance: Provenance.verified,
      source:
          'car-rental-web rental-detail-content.tsx and src/app/not-found.tsx; '
          'the actions My Rentals and Browse Cars reuse web labels',
    ),
    ElementGroup(
      name:
          'Layout: single column, Payment card first, dialog as an overlay '
          'on the screen, stacked period cells',
      provenance: Provenance.proposed,
      source: 'Presentation detail not fixed by a decision',
    ),
  ],
  notRendered: const [
    'Driver Details card (own name, username, email): open question O-10 '
        '(RNT-10)',
    'Damage reports card and the Report Damage entry (S6)',
    'The separate Payment status card from GET /rentals/{id}/payment, '
        '"Pay again" and payment failure text (S5)',
    'Converted price notes (D-11, W-05)',
    'Cancel on Confirmed (O-07)',
  ],
);
