import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:car_rental_mobile/src/dev_gallery/payment_fixture_data.dart';
import 'package:car_rental_mobile/src/dev_gallery/rental_fixture_data.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_detail_screen.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_payment_card.dart';
import 'package:flutter/widgets.dart';

void _noop() {}

void _noopId(int id) {}

Widget rentalDetailPaymentBody(RentalDetailViewState state) {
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
    cancelConfirmedEnabled: true,
  );
}

GalleryState _state(
  String id,
  String label,
  String api,
  Rental rental,
  RentalPaymentInfo info,
) {
  return GalleryState(
    id: id,
    label: label,
    api: api,
    builder: (_) => rentalDetailPaymentBody(
      RentalDetailViewState(
        today: rentalFixtureToday,
        rental: rental,
        payment: info,
      ),
    ),
  );
}

final rentalDetailPaymentScreen = GalleryScreen(
  id: 'rental-detail-payment',
  title: 'Rental detail, payment status',
  slice: 'S5',
  decisionRefs: const [
    'F-06',
    'F-07',
    'RNT-03',
    'RNT-07',
    'RNT-09',
    'PAY-03',
    'PAY-04',
    'D-11',
    'D-18',
    'D-20',
  ],
  states: [
    _state(
      'pending',
      'PENDING',
      'GET /api/v1/rentals/1041/payment: PaymentSummary status PENDING '
          '(web label "Awaiting payment"); CONFIRMED, window open: Pay now',
      rentalPayPending,
      paymentInfo(summaryPending),
    ),
    _state(
      'authorized',
      'AUTHORIZED',
      'PaymentSummary status AUTHORIZED (EUR): "Authorized"; no Pay entry; '
          'the web copy says the amount is captured at pick-up (PAY-04)',
      rentalPayAuthorized,
      paymentInfo(summaryAuthorized),
    ),
    _state(
      'captured',
      'CAPTURED',
      'PaymentSummary status CAPTURED on an IN_USE rental: "Paid"',
      rentalInUse,
      paymentInfo(summaryCaptured),
    ),
    _state(
      'failed',
      'FAILED',
      'PaymentSummary status FAILED with failureReason; CONFIRMED and '
          'payable again: Pay now',
      rentalPayFailed,
      paymentInfo(summaryFailed),
    ),
    _state(
      'payment-cancelled',
      'CANCELLED attempt',
      'PaymentSummary status CANCELLED with refundedAmount 0 on a CONFIRMED '
          'rental: "Amount (not charged)", the not-charged line and Pay '
          'again',
      rentalPayCancelledAttempt,
      paymentInfo(summaryCancelledAttempt),
    ),
    _state(
      'cancelled-released',
      'Rental cancelled, hold released',
      'After cancelling a CONFIRMED rental whose payment was AUTHORIZED: '
          'RentalRefundService cancels the payment, so GET /payment returns '
          'CANCELLED with refundedAmount 0 ("no money was taken")',
      rentalPayCancelledReleased,
      paymentInfo(summaryReleased),
    ),
    _state(
      'cancelled-refunded',
      'Rental cancelled, refunded',
      'After cancelling a CONFIRMED rental whose payment was already '
          'CAPTURED: RentalRefundService refunds the full amount; '
          'PaymentSummary status REFUNDED with refundedAmount',
      rentalPayCancelledRefunded,
      paymentInfo(summaryRefunded),
    ),
    _state(
      'partial-refund',
      'CAPTURED with a refund',
      'PaymentSummary refundedAmount above 0 (the web shows the Refunded '
          'row whenever it is above 0); status CAPTURED on a RETURNED '
          'rental',
      rentalReturned,
      paymentInfo(summaryPartialRefund),
    ),
    _state(
      'not-started',
      'No payment yet',
      '404 on GET /payment ("without a payment"): the web shows its empty '
          'message; CONFIRMED rental with paymentStatus absent: Pay now',
      rentalPayUnpaid,
      const RentalPaymentInfo(load: RentalPaymentLoad.notStarted),
    ),
    _state(
      'pay-later',
      'PENDING, window not open',
      'PENDING with paymentOpensOn in the future: Pay now disabled and the '
          'opening date shown (approved at 25eb0d9)',
      rentalPayLater,
      paymentInfo(summaryPending),
    ),
    _state(
      'loading',
      'Loading payment',
      'GET /api/v1/rentals/1041/payment in flight',
      rentalPayUnpaid,
      const RentalPaymentInfo(load: RentalPaymentLoad.loading),
    ),
    _state(
      'load-failed',
      'Payment failed to load',
      'GET /payment: no response, timeout or 5xx; the rest of the rental '
          'stays usable',
      rentalPayUnpaid,
      const RentalPaymentInfo(load: RentalPaymentLoad.failed),
    ),
  ],
  groups: const [
    ElementGroup(
      name:
          'Payment card: Status badge, Amount, "Amount (not charged)", '
          'Refunded, "This payment was cancelled and no money was taken."',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/entities/payment/ui/rental-payment-status.tsx '
          'and model/rental-payment.ts (isNeverChargedPayment); API '
          'PaymentSummary (status, amount, currency, refundedAmount, '
          'failureReason), no conversion (D-11)',
    ),
    ElementGroup(
      name:
          'Status labels: Awaiting payment, Authorized, Paid, Failed, '
          'Refunded, Cancelled',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/entities/payment/model/rental-payment.ts '
          'PAYMENT_STATUS_LABELS and status-presentation.ts (tones); API '
          'PaymentStatus enum PENDING, AUTHORIZED, CAPTURED, FAILED, '
          'REFUNDED, CANCELLED',
    ),
    ElementGroup(
      name:
          '"No payment has been started for this rental yet.", "Payment '
          'status could not be loaded."',
      provenance: Provenance.verified,
      source:
          'car-rental-web rental-payment-status.tsx (emptyMessage, load '
          'error)',
    ),
    ElementGroup(
      name: 'Pay now, Pay again, "Pay by ...", "Payment opens on ..."',
      provenance: Provenance.verified,
      source:
          'car-rental-web rental-detail.tsx and rental-payment-note.tsx; '
          'Pay again when the payment status is CANCELLED; the payable '
          'statuses are PENDING, FAILED and CANCELLED (isPayableStatus). '
          'The Pay entry itself was approved at 25eb0d9 (D-20)',
    ),
    ElementGroup(
      name:
          'The authorized line reuses "Your card is authorized. The amount '
          'is captured when you pick up the car."',
      provenance: Provenance.verified,
      source:
          'car-rental-web pay-rental.tsx AuthorizedView copy (PAY-04); '
          'showing it on the rental detail is PROPOSED placement',
    ),
    ElementGroup(
      name:
          'Cancel on a Confirmed rental (button; dialog in '
          'rental-cancel-confirmed)',
      provenance: Provenance.verified,
      source:
          'car-rental-api RentalStatus.canCancel and RentalLifecycleService.'
          'cancelRental; D-18 (RNT-07) moves it to S5. Button label and '
          'style are the approved Cancel of rental-detail',
    ),
    ElementGroup(
      name:
          'Layout: one Payment card that replaces the S4 entry card when '
          'payment data is present; the state line of the entry card is '
          'dropped as on the web',
      provenance: Provenance.proposed,
      source: 'Presentation detail not fixed by a decision',
    ),
  ],
  notRendered: const [
    'The REQUESTED rental has no payment card (as on the web)',
    'Everything below the Payment card is unchanged from rental-detail '
        '(approved 25eb0d9); the list card needs no S5 change, its Pay now '
        'opens pay-rental',
  ],
);
