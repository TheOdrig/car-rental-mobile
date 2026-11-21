import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:car_rental_mobile/src/dev_gallery/payment_fixture_data.dart';
import 'package:car_rental_mobile/src/features/payments/presentation/pay_rental_screen.dart';
import 'package:car_rental_mobile/src/features/payments/presentation/pay_rental_view_state.dart';
import 'package:flutter/widgets.dart';

void _noop() {}

Widget payRentalBody(PayRentalViewState state) {
  return PayRentalScreen(
    state: state,
    onBack: _noop,
    onPay: _noop,
    onTryAgain: _noop,
    onRefreshStatus: _noop,
    onViewRental: _noop,
    onMyRentals: _noop,
  );
}

PayRentalViewState _phase(PayRentalPhase phase) {
  return PayRentalViewState(
    rentalId: intentPending.rentalId,
    phase: phase,
    amount: intentPending.amount,
    currency: intentPending.currency,
  );
}

PayRentalViewState _blocked(
  PayRentalBlock block, {
  DateTime? opensOn,
  int? retryAfter,
}) {
  return PayRentalViewState(
    rentalId: intentPending.rentalId,
    phase: PayRentalPhase.blocked,
    block: block,
    opensOn: opensOn,
    retryAfterSeconds: retryAfter,
  );
}

GalleryState _state(
  String id,
  String label,
  String api,
  PayRentalViewState state,
) {
  return GalleryState(
    id: id,
    label: label,
    api: api,
    builder: (_) => payRentalBody(state),
  );
}

final payRentalScreen = GalleryScreen(
  id: 'pay-rental',
  title: 'Pay rental',
  slice: 'S5',
  decisionRefs: const [
    'F-07',
    'PAY-01',
    'PAY-02',
    'PAY-03',
    'PAY-04',
    'PAY-05',
    'PAY-06',
    'D-04',
    'D-11',
    'D-20',
  ],
  states: [
    _state(
      'default',
      'Ready to pay',
      'POST /api/v1/rentals/1041/payment-intent returned PaymentIntentResult '
          '(status PENDING, amount 356, currency USD, clientSecret, '
          'publishableKey pk_test_...); RentalResponse.paymentDueBy gives '
          '"Pay by". The primary action opens the native Stripe PaymentSheet '
          '(PAY-02); the sheet itself is not rendered here',
      payReady(),
    ),
    _state(
      'preparing',
      'Preparing',
      'POST /api/v1/rentals/1041/payment-intent in flight (it is idempotent: '
          'the same rental returns the same intent)',
      _phase(PayRentalPhase.preparing),
    ),
    _state(
      'processing',
      'Authorizing',
      'The sheet completed; GET /api/v1/rentals/1041/payment is polled '
          '(1 s, 2 s, then every 4 s, for at most 30 s) until the status is '
          'AUTHORIZED, CAPTURED or FAILED (PAY-03)',
      _phase(PayRentalPhase.processing),
    ),
    _state(
      'authorized',
      'Authorized',
      'PaymentSummary.status AUTHORIZED (or CAPTURED): the card is held and '
          'charged at pickup (PAY-04, ADR-011), so the screen never says '
          '"charged"',
      _phase(PayRentalPhase.authorized),
    ),
    _state(
      'authorized-stub',
      'Authorized (dev stub)',
      'Dev and test profiles use StubPaymentGateway: the intent comes back '
          'already AUTHORIZED, with a fake clientSecret (stub_secret_...) '
          'and no publishableKey, so the screen shows Authorized without '
          'opening a sheet. Same screen as Authorized (PAY-05, O-11)',
      _phase(PayRentalPhase.authorized),
    ),
    _state(
      'confirming',
      'Uncertain, still confirming',
      'The sheet completed but 30 s of polling did not reach a final status. '
          'Only a fresh GET /payment read decides; the app offers no new '
          'payment attempt from this screen',
      _phase(PayRentalPhase.confirming),
    ),
    _state(
      'status-unreachable',
      'Uncertain, status unreachable',
      'The sheet completed but GET /payment failed (no response, timeout or '
          '5xx). The payment may have gone through, so Refresh status is the '
          'only way forward',
      _phase(PayRentalPhase.statusUnreachable),
    ),
    _state(
      'failed',
      'Failed',
      'PaymentSummary.status FAILED with failureReason; without a reason the '
          'web shows "The payment was declined."',
      PayRentalViewState(
        rentalId: intentPending.rentalId,
        phase: PayRentalPhase.failed,
        failureReason: summaryFailed.failureReason,
      ),
    ),
    _state(
      'sheet-error',
      'Declined in the sheet',
      'The PaymentSheet returned a failure; its message is shown under the '
          'amount and the sheet can be opened again (the web shows '
          'stripe.confirmPayment error.message inline, or "The payment could '
          'not be completed.")',
      payReady(inlineError: 'Your card was declined.'),
    ),
    _state(
      'sheet-dismissed',
      'Sheet dismissed',
      'The user closed the PaymentSheet without paying (a native result with '
          'no API call); the screen returns to Ready with a neutral line',
      payReady(sheetDismissed: true),
    ),
    _state(
      'attempt-cancelled',
      'Earlier attempt cancelled',
      'The intent endpoint returned status CANCELLED for an earlier '
          'attempt; Pay again starts a new one (web CancelledView)',
      _phase(PayRentalPhase.attemptCancelled),
    ),
    _state(
      'window-not-open',
      'Window not open',
      '409 code PAYMENT_WINDOW_NOT_OPEN, "Payment opens on <date>"; '
          'RentalResponse.paymentOpensOn (2027-03-15) carries the same date. '
          'The code is read before the status, as on the web',
      _blocked(PayRentalBlock.windowNotOpen, opensOn: DateTime(2027, 3, 15)),
    ),
    _state(
      'deadline-passed',
      'Pay window expired',
      '409 code PAYMENT_DEADLINE_PASSED (ADR-014: later of start of '
          'startDate UTC and confirmedAt plus 12 h by default); the unpaid '
          'rental is released by the expiry job',
      _blocked(PayRentalBlock.deadlinePassed),
    ),
    _state(
      'not-confirmed',
      'Not payable, not confirmed',
      '400 on payment-intent: the rental is not CONFIRMED (still REQUESTED)',
      _blocked(PayRentalBlock.notConfirmed),
    ),
    _state(
      'already-paid',
      'Not payable, already paid',
      '409 INVALID_PAYMENT_STATE on payment-intent without a window or '
          'deadline code: the payment is already settled (CAPTURED)',
      _blocked(PayRentalBlock.alreadyPaid),
    ),
    _state(
      'rental-cancelled',
      'Not payable, rental cancelled',
      '409 INVALID_PAYMENT_STATE "Payment is closed because its rental was '
          'cancelled"; the web shows "Already paid" for every 409, see O-12',
      _blocked(PayRentalBlock.rentalCancelled),
    ),
    _state(
      'not-found',
      'Not found',
      '404 (the rental does not exist, belongs to another account, or has no '
          'payment)',
      _blocked(PayRentalBlock.notFound),
    ),
    _state(
      'unavailable',
      'Network error',
      'No response, timeout or 5xx on payment-intent',
      _blocked(PayRentalBlock.unavailable),
    ),
    _state(
      'rate-limited',
      'Rate limited',
      '429 with Retry-After 30 on payment-intent',
      _blocked(PayRentalBlock.rateLimited, retryAfter: 30),
    ),
    _state(
      'config-missing',
      'Payments not configured',
      'The intent is not secured and publishableKey is empty or does not '
          'start with pk_test_ (D-04, test mode only); see O-11',
      _blocked(PayRentalBlock.configMissing),
    ),
  ],
  groups: const [
    ElementGroup(
      name: 'Heading "Pay for rental CR-001041", screen title "Pay for Rental"',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/pay-rental/ui/pay-rental.tsx (Shell); '
          'src/app/(protected)/rentals/[id]/pay/page.tsx metadata title',
    ),
    ElementGroup(
      name:
          'Demo notice "Demo: Stripe test mode, use card 4242 4242 4242 '
          '4242 ..."',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/pay-rental/ui/demo-notice.tsx; shown '
          'on preparing, ready, failed and cancelled as on the web (D-04)',
    ),
    ElementGroup(
      name:
          '"Amount to authorize", amount, "Pay by ...", button "Pay <amount>", '
          '"Processing..."',
      provenance: Provenance.verified,
      source:
          'car-rental-web pay-rental.tsx ReadyView and payment-element-form.'
          'tsx; amount from PaymentIntentResult.amount and currency, no '
          'conversion (D-11); pay-by from RentalResponse.paymentDueBy',
    ),
    ElementGroup(
      name:
          'Off-session consent "By paying you allow us to charge the saved '
          'card later ..."',
      provenance: Provenance.verified,
      source:
          'car-rental-web pay-rental.tsx AuthorizedView (off-session-notice). '
          'The web shows it after paying; showing it also before the Pay '
          'button is PROPOSED placement of the same copy',
    ),
    ElementGroup(
      name:
          'Authorized: "Payment held; charged at pickup", "Your card is '
          'authorized. The amount is captured when you pick up the car.", '
          'View rental',
      provenance: Provenance.verified,
      source: 'car-rental-web pay-rental.tsx AuthorizedView (PAY-04)',
    ),
    ElementGroup(
      name:
          '"Preparing your payment...", "Authorizing your payment...", '
          '"We are confirming your payment" with Refresh status',
      provenance: Provenance.verified,
      source: 'car-rental-web pay-rental.tsx ProcessingView and ReadyView',
    ),
    ElementGroup(
      name:
          'Failed: "Payment failed", reason, "The payment was declined.", '
          'Try again; cancelled: "Payment cancelled", Pay again',
      provenance: Provenance.verified,
      source:
          'car-rental-web pay-rental.tsx FailedView and CancelledView; '
          'src/features/pay-rental/ui/payment-element-form.tsx '
          '(FALLBACK_REASON)',
    ),
    ElementGroup(
      name:
          'Blocked states: window not open, deadline passed, not confirmed, '
          'already paid, not found, unavailable, payments not configured',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/pay-rental/lib/payment-errors.ts '
          '(BLOCKS, CONFIG_MISSING_BLOCK, describePaymentError); '
          'car-rental-api PaymentWindowNotOpenException, '
          'PaymentDeadlinePassedException, InvalidPaymentStateException',
    ),
    ElementGroup(
      name:
          'Rental cancelled block: "Rental Cancelled", "This rental has been '
          'cancelled."',
      provenance: Provenance.verified,
      source:
          'car-rental-web rental-timeline.tsx (already ported in '
          'rentals_copy.dart); using it on the pay screen after a 409 is O-12',
    ),
    ElementGroup(
      name:
          'Rate-limit text "Too many attempts. Please try again in N seconds."',
      provenance: Provenance.verified,
      source:
          'rentals_copy.dart rateLimited (web rateLimitMessage); API 429 with '
          'Retry-After on payment-intent',
    ),
    ElementGroup(
      name:
          'Sheet dismissed line, status-unreachable line, Try again on the '
          'network error block, Refresh status on the unreachable state',
      provenance: Provenance.proposed,
      source:
          'No web equivalent: the web uses an inline Payment Element and '
          'has no dismissal and no retry on the unavailable block. Copy is '
          'listed under proposed microcopy',
    ),
    ElementGroup(
      name:
          'Layout: one card under the demo notice, stacked full-width '
          'buttons, outcome icon and tone',
      provenance: Provenance.proposed,
      source: 'Presentation detail not fixed by a decision',
    ),
  ],
  notRendered: const [
    'The Stripe PaymentSheet itself (native, opened by flutter_stripe; not '
        'in the gallery). While it is open the Ready screen stays behind it '
        'with the button disabled and "Processing..."',
    'Sign in again (401): the session layer refreshes or returns to login '
        '(D-03), no payment screen state',
    'Not your rental (403): the API answers 404 for rentals of other '
        'accounts, so the Not found state covers it',
    'Return URL and redirect handling: the web needs them for redirect '
        'payment methods; PaymentSheet handles 3-D Secure natively',
    '/booking/success and /booking/failure are the rental request result '
        'pages (S4), not payment pages',
  ],
);
