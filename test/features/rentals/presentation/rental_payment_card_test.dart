import 'package:car_rental_mobile/src/dev_gallery/cases/rental-cancel-confirmed/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/rental-detail-payment/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/payment_fixture_data.dart';
import 'package:car_rental_mobile/src/dev_gallery/rental_fixture_data.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_cancel_dialog.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_detail_screen.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_payment_card.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_payment_copy.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_view_mappers.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rentals_copy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/phone_harness.dart';

const _paymentExpected = <String, List<String>>{
  'pending': [
    RentalsCopy.paymentTitle,
    RentalPaymentsCopy.statusLabel,
    RentalPaymentsCopy.awaitingPayment,
    'Pay by Mar 11, 2027, 6:00 PM',
  ],
  'authorized': [
    RentalPaymentsCopy.authorized,
    RentalPaymentsCopy.authorizedNote,
  ],
  'captured': [RentalPaymentsCopy.paid],
  'failed': [RentalPaymentsCopy.failed, 'Your card was declined.'],
  'payment-cancelled': [
    RentalPaymentsCopy.cancelled,
    RentalPaymentsCopy.amountNotCharged,
    RentalPaymentsCopy.notCharged,
  ],
  'cancelled-released': [
    RentalPaymentsCopy.cancelled,
    RentalPaymentsCopy.amountNotCharged,
    RentalPaymentsCopy.notCharged,
  ],
  'cancelled-refunded': [
    RentalPaymentsCopy.refunded,
    RentalPaymentsCopy.refundedRow,
    r'$356.00',
  ],
  'partial-refund': [RentalPaymentsCopy.paid, RentalPaymentsCopy.refundedRow],
  'not-started': [RentalPaymentsCopy.notStarted],
  'pay-later': [RentalPaymentsCopy.awaitingPayment, RentalsCopy.payNow],
  'loading': [RentalsCopy.paymentTitle],
  'load-failed': [RentalPaymentsCopy.loadFailed],
};

const _cancelExpected = <String, List<String>>{
  'authorized': [
    RentalsCopy.cancelDetailTitle,
    RentalsCopy.cancelListDescription,
    RentalsCopy.keepRental,
  ],
  'unpaid': [RentalPaymentsProposedCopy.cancelUnpaid],
  'captured': [RentalsCopy.cancelDetailTitle],
  'cancelling': [RentalsCopy.cancelling],
  'failed-payment': [
    RentalsCopy.cancelFailedTitle,
    RentalPaymentsProposedCopy.cancelPaymentFailed,
  ],
};

RentalDetailScreen _screen(
  RentalDetailViewState state, {
  bool cancelConfirmedEnabled = true,
  VoidCallback? onCancel,
  VoidCallback? onPay,
}) {
  return RentalDetailScreen(
    state: state,
    onBack: () {},
    onRetry: () {},
    onOpenRentals: () {},
    onBrowseCars: () {},
    onCancel: onCancel ?? () {},
    onKeepRental: () {},
    onConfirmCancel: () {},
    onPay: onPay ?? () {},
    onOpenCar: (_) {},
    cancelConfirmedEnabled: cancelConfirmedEnabled,
  );
}

void main() {
  defineStateRenderTests(rentalDetailPaymentScreen, _paymentExpected);
  defineStateRenderTests(rentalCancelConfirmedScreen, _cancelExpected);

  group('payment status coverage', () {
    for (final status in RentalPaymentStatus.values) {
      test('every PaymentStatus has a label: ${status.name}', () {
        expect(paymentStatusLabel(status), isNotEmpty);
      });
    }

    test('labels follow the web PAYMENT_STATUS_LABELS', () {
      expect(RentalPaymentStatus.values.map(paymentStatusLabel).toList(), [
        'Awaiting payment',
        'Authorized',
        'Paid',
        'Failed',
        'Refunded',
        'Cancelled',
      ]);
    });

    test('only PENDING, FAILED and CANCELLED are payable', () {
      expect(isPayablePaymentStatus(null), isTrue);
      expect(isPayablePaymentStatus(RentalPaymentStatus.pending), isTrue);
      expect(isPayablePaymentStatus(RentalPaymentStatus.failed), isTrue);
      expect(isPayablePaymentStatus(RentalPaymentStatus.cancelled), isTrue);
      expect(isPayablePaymentStatus(RentalPaymentStatus.authorized), isFalse);
      expect(isPayablePaymentStatus(RentalPaymentStatus.captured), isFalse);
      expect(isPayablePaymentStatus(RentalPaymentStatus.refunded), isFalse);
    });
  });

  group('behaviour', () {
    testWidgets('Pay again replaces Pay now after a cancelled attempt', (
      tester,
    ) async {
      await pumpPhoneWidget(
        tester,
        Builder(
          builder: rentalDetailPaymentScreen
              .stateOf('payment-cancelled')
              .builder,
        ),
        height: 3000,
      );
      expect(find.text(RentalPaymentsCopy.payAgain), findsOneWidget);
      expect(find.text(RentalsCopy.payNow), findsNothing);
    });

    testWidgets('no Pay entry once the payment is authorized or captured', (
      tester,
    ) async {
      for (final id in ['authorized', 'captured', 'cancelled-released']) {
        await pumpPhoneWidget(
          tester,
          Builder(builder: rentalDetailPaymentScreen.stateOf(id).builder),
          height: 3000,
        );
        expect(find.text(RentalsCopy.payNow), findsNothing, reason: id);
        expect(find.text(RentalPaymentsCopy.payAgain), findsNothing);
      }
    });

    testWidgets('Pay now is disabled before the window opens', (tester) async {
      await pumpPhoneWidget(
        tester,
        Builder(
          builder: rentalDetailPaymentScreen.stateOf('pay-later').builder,
        ),
        height: 3000,
      );
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, RentalsCopy.payNow),
      );
      expect(button.onPressed, isNull);
      expect(find.text('Payment opens on Mar 15, 2027'), findsOneWidget);
    });

    testWidgets(
      'Cancel is offered on Confirmed only when payments are enabled',
      (tester) async {
        final state = RentalDetailViewState(
          today: rentalFixtureToday,
          rental: rentalPayAuthorized,
          payment: paymentInfo(summaryAuthorized),
        );
        await pumpPhoneWidget(tester, _screen(state), height: 3000);
        expect(find.text(RentalsCopy.cancelAction), findsOneWidget);
        await pumpPhoneWidget(
          tester,
          _screen(state, cancelConfirmedEnabled: false),
          height: 3000,
        );
        expect(find.text(RentalsCopy.cancelAction), findsNothing);
      },
    );

    testWidgets('the detail without payment data is unchanged', (tester) async {
      await pumpPhoneWidget(
        tester,
        _screen(
          RentalDetailViewState(
            today: rentalFixtureToday,
            rental: rentalConfirmedAuthorized,
          ),
        ),
        height: 3000,
      );
      expect(find.text(RentalsCopy.paymentAuthorized), findsOneWidget);
      expect(find.text(RentalPaymentsCopy.statusLabel), findsNothing);
    });

    testWidgets('the cancel dialog is locked while cancelling', (tester) async {
      await pumpPhoneWidget(
        tester,
        Builder(
          builder: rentalCancelConfirmedScreen.stateOf('cancelling').builder,
        ),
      );
      final keep = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, RentalsCopy.keepRental),
      );
      expect(keep.onPressed, isNull);
    });
  });

  group('cancel outcome', () {
    test('follows the payment status of the rental', () {
      expect(
        cancelPaymentOutcome(rentalPayAuthorized),
        CancelPaymentOutcome.authorized,
      );
      expect(
        cancelPaymentOutcome(rentalPayUnpaid),
        CancelPaymentOutcome.unpaid,
      );
      expect(
        cancelPaymentOutcome(rentalPayPending),
        CancelPaymentOutcome.unpaid,
      );
      expect(
        cancelPaymentOutcome(rentalPayFailed),
        CancelPaymentOutcome.unpaid,
      );
      expect(
        cancelPaymentOutcome(rentalPayCapturedConfirmed),
        CancelPaymentOutcome.captured,
      );
      expect(cancelPaymentOutcome(rentalRequested), CancelPaymentOutcome.none);
    });
  });

  group('stress', () {
    for (final scale in const [1.0, 1.5]) {
      for (final dark in const [false, true]) {
        for (final status in RentalPaymentStatus.values) {
          testWidgets('long payment values ${status.name} $scale $dark', (
            tester,
          ) async {
            final rental = Rental(
              id: 9223372036854775,
              car: stressRental.car,
              startDate: stressRental.startDate,
              endDate: stressRental.endDate,
              days: stressRental.days,
              dailyPrice: stressRental.dailyPrice,
              totalPrice: 98765432109.87,
              currency: 'TRY',
              status: RentalStatus.confirmed,
              createTime: stressRental.createTime,
              paymentDueBy: DateTime(2027, 12, 31, 23, 59),
              paymentStatus: status,
            );
            await pumpPhoneWidget(
              tester,
              _screen(
                RentalDetailViewState(
                  today: rentalFixtureToday,
                  rental: rental,
                  payment: RentalPaymentInfo(
                    summary: RentalPaymentSummaryView(
                      status: status,
                      amount: 98765432109.87,
                      currency: 'TRY',
                      refundedAmount: 98765432109.87,
                      failureReason: List.filled(
                        10,
                        'The issuer refused the authorization of the card.',
                      ).join(' '),
                    ),
                  ),
                ),
              ),
              textScale: scale,
              dark: dark,
              height: 8000,
            );
            expect(tester.takeException(), isNull);
          });
        }
        for (final outcome in CancelPaymentOutcome.values) {
          testWidgets('long cancel dialog ${outcome.name} $scale $dark', (
            tester,
          ) async {
            await pumpPhoneWidget(
              tester,
              _screen(
                RentalDetailViewState(
                  today: rentalFixtureToday,
                  rental: rentalPayAuthorized,
                  cancelDialog: CancelDialogState(
                    rental: stressRental,
                    variant: CancelDialogVariant.detail,
                    phase: CancelDialogPhase.failed,
                    errorMessage: List.filled(
                      10,
                      RentalPaymentsProposedCopy.cancelPaymentFailed,
                    ).join(' '),
                    outcome: outcome,
                  ),
                ),
              ),
              textScale: scale,
              dark: dark,
            );
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  });
}
