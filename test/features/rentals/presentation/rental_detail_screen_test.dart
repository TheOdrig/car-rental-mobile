import 'package:car_rental_mobile/src/dev_gallery/cases/rental-detail/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/rental_fixture_data.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_cancel_dialog.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_detail_screen.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rentals_copy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/phone_harness.dart';

const _topTexts = {
  'requested': ['Rental CR-001042', 'Requested', RentalsCopy.cancelAction],
  'confirmed-pay': ['Rental CR-001041', 'Confirmed'],
  'confirmed-pay-later': ['Rental CR-001040', 'Confirmed'],
  'confirmed-authorized': ['Rental CR-001039', 'Confirmed'],
  'in-use': ['Rental CR-001038', 'In use'],
  'returned': ['Rental CR-001030', 'Returned'],
  'cancelled': ['Cancelled by you', 'Reason: My plans changed.'],
  'cancelled-system': ['Cancelled automatically (payment not completed)'],
  'cancel-confirm': [
    RentalsCopy.cancelDetailTitle,
    RentalsCopy.cancelDetailDescription,
    RentalsCopy.keepRental,
  ],
  'cancelling': [RentalsCopy.cancelling],
  'cancel-failed': [
    RentalsCopy.cancelFailedTitle,
    RentalsCopy.cancelNotAllowed,
  ],
  'loading': <String>[],
  'not-found': [
    RentalsCopy.pageNotFoundTitle,
    RentalsCopy.myRentals,
    RentalsCopy.browseCars,
  ],
  'error': [RentalsCopy.detailErrorTitle, RentalsCopy.tryAgain],
};

final _fullTexts = <String, List<String>>{
  'requested': [
    RentalsCopy.vehicleDetails,
    RentalsCopy.bookingNote,
    RentalsCopy.periodTitle,
    RentalsCopy.summaryTitle,
    'Early booking discount',
    r'-$20.80',
    r'+$9.36',
    r'$196.56',
    RentalsCopy.timelineTitle,
    RentalsCopy.requestSubmitted,
    RentalsCopy.waitingReview,
  ],
  'confirmed-pay': [
    RentalsCopy.paymentTitle,
    'Pay by Mar 11, 2027, 6:00 PM',
    RentalsCopy.payNow,
    RentalsCopy.approvalNote,
    'Approved Mar 9, 2027, 4:10 PM',
  ],
  'confirmed-pay-later': [RentalsCopy.payNow, 'Payment opens on Mar 15, 2027'],
  'confirmed-authorized': [RentalsCopy.paymentAuthorized],
  'in-use': [
    RentalsCopy.pickupNote,
    'In use since Mar 8, 2027, 10:05 AM',
    RentalsCopy.paymentPaid,
  ],
  'returned': [
    RentalsCopy.returnNote,
    'Returned Feb 23, 2027, 5:40 PM',
    RentalsCopy.paymentPaid,
  ],
  'cancelled': [RentalsCopy.cancelledTitle, RentalsCopy.cancelledDescription],
};

const _noCancel = [
  'confirmed-pay',
  'confirmed-pay-later',
  'confirmed-authorized',
  'in-use',
  'returned',
  'cancelled',
  'cancelled-system',
];

RentalDetailScreen _screen(
  RentalDetailViewState state, {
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
  );
}

Rental _stressOf(RentalStatus status) {
  return Rental(
    id: stressRental.id,
    car: stressRental.car,
    startDate: stressRental.startDate,
    endDate: stressRental.endDate,
    days: stressRental.days,
    dailyPrice: stressRental.dailyPrice,
    totalPrice: stressRental.totalPrice,
    currency: stressRental.currency,
    status: status,
    createTime: stressRental.createTime,
    originalPrice: stressRental.originalPrice,
    totalSavings: stressRental.totalSavings,
    priceAdjustments: stressRental.priceAdjustments,
    notes: stressRental.notes,
    approvalNotes: stressRental.approvalNotes,
    pickupNotes: stressRental.approvalNotes,
    returnNotes: stressRental.approvalNotes,
    cancellationReason: stressRental.cancellationReason,
    cancelledBy: stressRental.cancelledBy,
    paymentOpensOn: DateTime(2027, 4, 1),
    paymentDueBy: DateTime(2027, 4, 2, 23, 59),
    confirmedAt: DateTime(2027, 3, 10, 9, 5),
    pickedUpAt: DateTime(2027, 3, 12, 9, 5),
    returnedAt: DateTime(2027, 4, 5, 9, 5),
  );
}

void main() {
  defineStateRenderTests(rentalDetailScreen, _topTexts);

  group('rental detail renders full content in a tall viewport', () {
    for (final state in rentalDetailScreen.states) {
      for (final scale in const [1.0, 1.5]) {
        for (final dark in const [false, true]) {
          testWidgets('${state.id} scale $scale ${dark ? 'dark' : 'light'}', (
            tester,
          ) async {
            await pumpPhoneWidget(
              tester,
              Builder(builder: state.builder),
              textScale: scale,
              dark: dark,
              height: 4000,
            );
            expect(tester.takeException(), isNull);
            for (final text in _fullTexts[state.id] ?? const <String>[]) {
              expect(find.text(text), findsWidgets, reason: text);
            }
            if (_noCancel.contains(state.id)) {
              expect(
                find.text(RentalsCopy.cancelAction),
                findsNothing,
                reason: state.id,
              );
            }
          });
        }
      }
    }
  });

  group('behaviour', () {
    testWidgets('Cancel only asks; it does not cancel by itself', (
      tester,
    ) async {
      var calls = 0;
      await pumpPhoneWidget(
        tester,
        _screen(
          RentalDetailViewState(
            today: rentalFixtureToday,
            rental: rentalRequested,
          ),
          onCancel: () => calls++,
        ),
        height: 3000,
      );
      await tester.tap(find.text(RentalsCopy.cancelAction));
      expect(calls, 1);
    });

    testWidgets('Pay now is disabled before the window opens', (tester) async {
      await pumpPhoneWidget(
        tester,
        _screen(
          RentalDetailViewState(
            today: rentalFixtureToday,
            rental: rentalConfirmedLater,
          ),
        ),
        height: 3000,
      );
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, RentalsCopy.payNow),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('Pay now is enabled when the window is open', (tester) async {
      var calls = 0;
      await pumpPhoneWidget(
        tester,
        _screen(
          RentalDetailViewState(
            today: rentalFixtureToday,
            rental: rentalConfirmedPayable,
          ),
          onPay: () => calls++,
        ),
        height: 3000,
      );
      await tester.tap(find.text(RentalsCopy.payNow));
      expect(calls, 1);
    });

    testWidgets('the dialog is locked while cancelling', (tester) async {
      await pumpPhoneWidget(
        tester,
        Builder(builder: rentalDetailScreen.stateOf('cancelling').builder),
      );
      final keep = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, RentalsCopy.keepRental),
      );
      expect(keep.onPressed, isNull);
    });
  });

  group('stress', () {
    final longError = List.filled(
      10,
      'The server answered with a very long explanation of what went wrong.',
    ).join(' ');
    for (final scale in const [1.0, 1.5]) {
      for (final dark in const [false, true]) {
        for (final status in RentalStatus.values) {
          testWidgets('long values ${status.name} $scale $dark', (
            tester,
          ) async {
            await pumpPhoneWidget(
              tester,
              _screen(
                RentalDetailViewState(
                  today: rentalFixtureToday,
                  rental: _stressOf(status),
                ),
              ),
              textScale: scale,
              dark: dark,
              height: 8000,
            );
            expect(tester.takeException(), isNull);
          });
        }

        testWidgets('long cancel failure text $scale $dark', (tester) async {
          await pumpPhoneWidget(
            tester,
            _screen(
              RentalDetailViewState(
                today: rentalFixtureToday,
                rental: stressRental,
                cancelDialog: CancelDialogState(
                  rental: stressRental,
                  variant: CancelDialogVariant.detail,
                  phase: CancelDialogPhase.failed,
                  errorMessage: longError,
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
  });
}
