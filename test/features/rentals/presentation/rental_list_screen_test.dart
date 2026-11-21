import 'package:car_rental_mobile/src/dev_gallery/cases/rental-list/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/rental_fixture_data.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_cancel_dialog.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_list_screen.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rentals_copy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/phone_harness.dart';

const _topTexts = {
  'default': [
    RentalsCopy.rentalsTitle,
    RentalsCopy.rentalsDescription,
    RentalsCopy.totalRentals,
    RentalsCopy.activeTrips,
  ],
  'upcoming-tab': ['Toyota Corolla'],
  'cancelled-tab': ['Cancelled by you', 'Reason: My plans changed.'],
  'cancel-confirm': [
    RentalsCopy.cancelListTitle,
    RentalsCopy.keepRental,
    RentalsCopy.cancelListConfirm,
  ],
  'loading': [RentalsCopy.rentalsTitle],
  'empty': ['No rentals yet', RentalsCopy.browseCars],
  'tab-empty': ['No active trips'],
  'error': [RentalsCopy.listErrorTitle, RentalsCopy.tryAgain],
};

Widget _screen(
  RentalListViewState state, {
  void Function(RentalAction, Rental)? onAction,
  ValueChanged<RentalTab>? onTab,
}) {
  return Scaffold(
    body: RentalListScreen(
      state: state,
      onTabChanged: onTab ?? (_) {},
      onRetry: () {},
      onBrowseCars: () {},
      onOpenRental: (_) {},
      onAction: onAction ?? (_, _) {},
      onKeepRental: () {},
      onConfirmCancel: () {},
    ),
  );
}

void main() {
  defineStateRenderTests(rentalListScreen, _topTexts);

  group('rental list renders every status in a tall viewport', () {
    for (final scale in const [1.0, 1.5]) {
      for (final dark in const [false, true]) {
        testWidgets('default scale $scale ${dark ? 'dark' : 'light'}', (
          tester,
        ) async {
          await pumpPhoneWidget(
            tester,
            _screen(
              RentalListViewState(
                today: rentalFixtureToday,
                rentals: fixtureRentals,
              ),
            ),
            textScale: scale,
            dark: dark,
            height: 6000,
          );
          expect(tester.takeException(), isNull);
          for (final status in RentalStatus.values) {
            expect(
              find.text(RentalsCopy.statusLabel(status)),
              findsWidgets,
              reason: status.name,
            );
          }
          for (final text in [
            'Cancelled by you',
            'Cancelled by our team',
            'Cancelled automatically (payment not completed)',
            'Payment authorized',
            'Pay by Mar 11, 2027, 6:00 PM',
            'Payment opens on Mar 15, 2027',
            'Pay Now',
            'Book Again',
          ]) {
            expect(find.text(text), findsWidgets, reason: text);
          }
        });
      }
    }
  });

  group('behaviour', () {
    testWidgets('tabs report the tapped tab', (tester) async {
      RentalTab? tapped;
      await pumpPhoneWidget(
        tester,
        _screen(
          RentalListViewState(
            today: rentalFixtureToday,
            rentals: fixtureRentals,
          ),
          onTab: (tab) => tapped = tab,
        ),
      );
      await tester.tap(find.text('Upcoming'));
      expect(tapped, RentalTab.upcoming);
    });

    testWidgets('Pay Now is disabled before the payment window opens', (
      tester,
    ) async {
      await pumpPhoneWidget(
        tester,
        _screen(
          RentalListViewState(
            today: rentalFixtureToday,
            rentals: [rentalConfirmedLater],
          ),
        ),
        height: 3000,
      );
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Pay Now'),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('Cancel appears only on a Requested card and reports it', (
      tester,
    ) async {
      final actions = <RentalAction>[];
      await pumpPhoneWidget(
        tester,
        _screen(
          RentalListViewState(
            today: rentalFixtureToday,
            rentals: fixtureRentals,
          ),
          onAction: (action, rental) => actions.add(action),
        ),
        height: 6000,
      );
      expect(find.widgetWithText(OutlinedButton, 'Cancel'), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
      expect(actions, [RentalAction.cancel]);
    });

    testWidgets('the dialog buttons are locked while cancelling', (
      tester,
    ) async {
      await pumpPhoneWidget(
        tester,
        _screen(
          RentalListViewState(
            today: rentalFixtureToday,
            rentals: fixtureRentals,
            cancelDialog: CancelDialogState(
              rental: rentalRequested,
              variant: CancelDialogVariant.list,
              phase: CancelDialogPhase.cancelling,
            ),
          ),
        ),
      );
      final keep = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, RentalsCopy.keepRental),
      );
      expect(keep.onPressed, isNull);
    });
  });

  group('stress', () {
    for (final scale in const [1.0, 1.5]) {
      for (final dark in const [false, true]) {
        testWidgets('many rentals and long values $scale $dark', (
          tester,
        ) async {
          await pumpPhoneWidget(
            tester,
            _screen(
              RentalListViewState(
                today: rentalFixtureToday,
                rentals: [stressRental, ...manyRentals(60)],
              ),
            ),
            textScale: scale,
            dark: dark,
            height: 30000,
          );
          expect(tester.takeException(), isNull);
        });

        testWidgets('long cancel dialog values $scale $dark', (tester) async {
          await pumpPhoneWidget(
            tester,
            _screen(
              RentalListViewState(
                today: rentalFixtureToday,
                rentals: [stressRental],
                cancelDialog: CancelDialogState(
                  rental: stressRental,
                  variant: CancelDialogVariant.list,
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
