import 'package:car_rental_mobile/src/dev_gallery/cases/rental-detail-payment/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:car_rental_mobile/src/dev_gallery/payment_fixture_data.dart';
import 'package:car_rental_mobile/src/dev_gallery/rental_fixture_data.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_cancel_dialog.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_detail_screen.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_payment_copy.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_view_mappers.dart';

GalleryState _state(
  String id,
  String label,
  String api,
  Rental rental, {
  CancelDialogPhase phase = CancelDialogPhase.confirm,
  String? error,
}) {
  return GalleryState(
    id: id,
    label: label,
    api: api,
    builder: (_) => rentalDetailPaymentBody(
      RentalDetailViewState(
        today: rentalFixtureToday,
        rental: rental,
        cancelDialog: CancelDialogState(
          rental: rental,
          variant: CancelDialogVariant.detail,
          phase: phase,
          errorMessage: error,
          outcome: cancelPaymentOutcome(rental),
        ),
      ),
    ),
  );
}

final rentalCancelConfirmedScreen = GalleryScreen(
  id: 'rental-cancel-confirmed',
  title: 'Cancel a confirmed rental',
  slice: 'S5',
  decisionRefs: const [
    'F-06',
    'RNT-04',
    'RNT-07',
    'PAY-04',
    'PAY-07',
    'D-11',
    'D-18',
  ],
  states: [
    _state(
      'authorized',
      'Payment authorized',
      'POST /api/v1/rentals/1039/cancel on a CONFIRMED rental with '
          'paymentStatus AUTHORIZED: RentalRefundService cancels the '
          'PaymentIntent, so the hold is released and nothing is charged',
      rentalPayAuthorized,
    ),
    _state(
      'unpaid',
      'Not paid yet',
      'CONFIRMED with paymentStatus absent, PENDING or FAILED: the payment '
          'is cancelled before any capture, nothing was taken',
      rentalPayUnpaid,
    ),
    _state(
      'captured',
      'Payment captured',
      'CONFIRMED with paymentStatus CAPTURED (the API handles it although '
          'capture normally happens at pick-up, when the rental is IN_USE): '
          'a full refund of the payment amount',
      rentalPayCapturedConfirmed,
    ),
    _state(
      'cancelling',
      'Cancelling',
      'POST /cancel in flight; the API releases or refunds the payment '
          'before it marks the rental cancelled, so this can take a moment',
      rentalPayAuthorized,
      phase: CancelDialogPhase.cancelling,
    ),
    _state(
      'failed-payment',
      'Payment could not be released',
      '402 PAYMENT_FAILED ("Refund failed" or "Payment cancellation '
          'failed"): the rental is not cancelled; the dialog stays open',
      rentalPayAuthorized,
      phase: CancelDialogPhase.failed,
      error: RentalPaymentsProposedCopy.cancelPaymentFailed,
    ),
  ],
  groups: const [
    ElementGroup(
      name:
          'Dialog title "Cancel Rental" or "Cancel Rental Reservation?", '
          '"Are you sure you want to cancel this rental? This action cannot '
          'be undone.", Keep Rental, Cancel Rental, "Cancelling..."',
      provenance: Provenance.verified,
      source:
          'car-rental-web cancel-rental-dialog.tsx and rental-card.tsx '
          '(the card wording is used because the detail wording says '
          '"rental request"); approved at 25eb0d9 (RNT-04)',
    ),
    ElementGroup(
      name:
          'Refund and hold outcome note: authorized, not paid yet, '
          'captured',
      provenance: Provenance.proposed,
      source:
          'No customer-facing web copy exists. The web admin cancel says '
          '"The customer is notified and any authorized payment is released." '
          '(process-rentals admin-rental-detail.ts). The wording here states '
          'what RentalRefundService does per payment status; see O-13 (PAY-07)',
    ),
    ElementGroup(
      name: 'Cancel failure on a payment error',
      provenance: Provenance.proposed,
      source:
          'The web shows the raw API message for errors other than '
          'RENTAL_CANCEL_NOT_ALLOWED; the API text names the gateway '
          'transaction, so a customer sentence is proposed (O-13)',
    ),
    ElementGroup(
      name: 'Amounts in the API currency, no conversion',
      provenance: Provenance.verified,
      source: 'D-11; RentalResponse.totalPrice and currency',
    ),
  ],
  notRendered: const [
    'The outcome after success: the dialog closes and the rental detail '
        'shows Cancelled with the payment card (rental-detail-payment '
        'cancelled-released and cancelled-refunded)',
    'Cancel from the rental list: not offered for Confirmed; the list card '
        'is unchanged',
    'The optional cancel reason (API max 500) is not asked, as on the web',
  ],
);
