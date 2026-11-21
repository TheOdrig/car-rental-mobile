import 'package:car_rental_mobile/src/dev_gallery/cases/rental-request/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/catalog_fixture_data.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_detail.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_status.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/price_preview.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_request_screen.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rentals_copy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/phone_harness.dart';

const _topTexts = {
  'default': [RentalsCopy.checkoutTitle, 'Toyota Corolla'],
  'price-loading': ['Toyota Corolla'],
  'price-failed': ['Toyota Corolla'],
  'submitting': ['Toyota Corolla'],
  'success': [RentalsCopy.successTitle, 'CR-001042'],
  'uncertain': ['Toyota Corolla'],
  'dates-taken': ['Toyota Corolla'],
  'car-unavailable': ['Toyota Corolla'],
  'open-limit': ['Toyota Corolla'],
  'too-long': ['Toyota Corolla'],
  'too-far-ahead': ['Toyota Corolla'],
  'start-in-past': ['Toyota Corolla'],
  'end-before-start': ['Toyota Corolla'],
  'rate-limited': ['Toyota Corolla'],
  'error': ['Toyota Corolla'],
  'loading': [RentalsCopy.checkoutTitle],
  'load-error': [RentalsCopy.carLoadErrorTitle, RentalsCopy.tryAgain],
  'not-found': [RentalsCopy.carNotFoundTitle, RentalsCopy.carNotFoundMessage],
  'missing-dates': [RentalsCopy.missingTitle, RentalsCopy.browseCars],
  'invalid-dates': [
    RentalsCopy.invalidDatesTitle,
    RentalsCopy.startInPast,
    RentalsCopy.chooseDifferentDates,
  ],
};

final _fullTexts = <String, List<String>>{
  'default': [
    RentalsCopy.howTitle,
    RentalsCopy.notesTitle,
    RentalsCopy.requestRental,
    RentalsCopy.noPaymentNote,
    r'$196.56',
  ],
  'price-failed': [r'$208.00'],
  'submitting': [RentalsCopy.processing],
  'success': [
    RentalsCopy.successSubtitle,
    RentalsCopy.nextReview,
    RentalsCopy.nextCardHold,
    RentalsProposedCopy.expiresNote,
    RentalsCopy.viewBookingDetails,
    RentalsCopy.returnToHome,
  ],
  'uncertain': [
    RentalsProposedCopy.uncertainTitle,
    RentalsProposedCopy.uncertainBody,
    RentalsProposedCopy.uncertainPaused,
    RentalsProposedCopy.checkAgain,
    RentalsCopy.myRentals,
  ],
  'dates-taken': [RentalsCopy.carBooked],
  'open-limit': [RentalsCopy.openRequestLimit(3)],
  'too-long': [RentalsCopy.tooLong(30)],
  'too-far-ahead': [RentalsCopy.tooFarAhead(180)],
  'start-in-past': [RentalsCopy.startInPast],
  'end-before-start': [RentalsCopy.endBeforeStart],
  'rate-limited': ['Too many attempts. Please try again in 45 seconds.'],
  'error': [RentalsProposedCopy.genericError],
};

const _disabledStates = {
  'price-loading',
  'submitting',
  'uncertain',
  'dates-taken',
  'car-unavailable',
};

RentalRequestScreen _screen({
  RentalRequestViewState? state,
  VoidCallback? onSubmit,
  ValueChanged<String>? onNotesChanged,
}) {
  return RentalRequestScreen(
    state:
        state ??
        RentalRequestViewState(
          car: fixtureCarDetail,
          startDate: DateTime(2027, 3, 12),
          endDate: DateTime(2027, 3, 15),
          price: fixturePricePreview,
        ),
    onBack: () {},
    onNotesChanged: onNotesChanged ?? (_) {},
    onSubmit: onSubmit ?? () {},
    onRetry: () {},
    onBrowseCars: () {},
    onChooseDifferentDates: () {},
    onOpenRentals: () {},
    onCheckAgain: () {},
    onViewBooking: () {},
    onReturnHome: () {},
  );
}

void main() {
  defineStateRenderTests(rentalRequestScreen, _topTexts);

  group('rental request renders full content in a tall viewport', () {
    for (final state in rentalRequestScreen.states) {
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
          });
        }
      }
    }
  });

  group('RNT-01 submit rules', () {
    for (final state in rentalRequestScreen.states.where(
      (s) => const [
        'default',
        'price-failed',
        'open-limit',
        'error',
        'rate-limited',
        'price-loading',
        'submitting',
        'uncertain',
        'dates-taken',
        'car-unavailable',
      ].contains(s.id),
    )) {
      testWidgets('${state.id} button enabled only when sending is safe', (
        tester,
      ) async {
        await pumpPhoneWidget(
          tester,
          Builder(builder: state.builder),
          height: 4000,
        );
        final button = tester.widget<FilledButton>(find.byType(FilledButton));
        expect(
          button.onPressed == null,
          _disabledStates.contains(state.id),
          reason: state.id,
        );
      });
    }

    testWidgets('pressing Request Rental calls onSubmit once', (tester) async {
      var calls = 0;
      await pumpPhoneWidget(
        tester,
        _screen(onSubmit: () => calls++),
        height: 4000,
      );
      await tester.tap(find.text(RentalsCopy.requestRental));
      expect(calls, 1);
    });

    testWidgets('typing a note reports it and updates the counter', (
      tester,
    ) async {
      String? last;
      await pumpPhoneWidget(
        tester,
        _screen(onNotesChanged: (value) => last = value),
        height: 4000,
      );
      await tester.enterText(find.byType(TextField), 'Window seat please');
      await tester.pump();
      expect(last, 'Window seat please');
      expect(find.text('18/1000'), findsOneWidget);
    });
  });

  group('stress', () {
    const longCar = CarDetail(
      id: 9,
      brand: 'Mercedes-Benz-AMG-Performance-Edition',
      model:
          'GT63SE-Performance-4MATIC-Plus-Shooting-Brake-Limited-Anniversary '
          'Edition with a very long trim description',
      productionYear: 2024,
      price: 12345678.9,
      currency: 'TRY',
      status: CarStatus.available,
      fuelType: 'Plug-in hybrid with a long fuel label',
      transmissionType: 'Dual-clutch automatic transmission',
    );
    const hugePrice = PricePreview(
      basePrice: 12345678.9,
      baseTotalPrice: 370370367,
      finalPrice: 351851848.65,
      effectiveDailyPrice: 11728394.96,
      totalSavings: 18518518.35,
      combinedMultiplier: 0.95,
      rentalDays: 30,
      appliedModifiers: [
        PriceModifier(
          strategyName: 'LONG',
          description:
              'Long rental discount for rentals of more than twenty-five '
              'consecutive days with a very long description',
          multiplier: 0.95,
          isDiscount: true,
          formattedPercentage: '-5.00%',
        ),
      ],
    );
    final longError = List.filled(
      12,
      'The server answered with a very long explanation of what went wrong.',
    ).join(' ');
    final longNotes = List.filled(40, 'note').join(' ');

    for (final scale in const [1.0, 1.5]) {
      for (final dark in const [false, true]) {
        testWidgets('long car, huge price and long error $scale $dark', (
          tester,
        ) async {
          await pumpPhoneWidget(
            tester,
            _screen(
              state: RentalRequestViewState(
                car: longCar,
                startDate: DateTime(2027, 3, 12),
                endDate: DateTime(2027, 4, 10),
                price: hugePrice,
                notes: longNotes,
                errorMessage: longError,
              ),
            ),
            textScale: scale,
            dark: dark,
            height: 6000,
          );
          expect(tester.takeException(), isNull);
        });

        for (final phase in [
          RentalSubmitPhase.success,
          RentalSubmitPhase.uncertain,
        ]) {
          testWidgets('long car on ${phase.name} $scale $dark', (tester) async {
            await pumpPhoneWidget(
              tester,
              _screen(
                state: RentalRequestViewState(
                  car: longCar,
                  startDate: DateTime(2027, 3, 12),
                  endDate: DateTime(2027, 4, 10),
                  price: hugePrice,
                  submit: phase,
                  createdRentalId: 987654321,
                ),
              ),
              textScale: scale,
              dark: dark,
              height: 6000,
            );
            expect(tester.takeException(), isNull);
          });
        }

        testWidgets('long invalid-dates text $scale $dark', (tester) async {
          await pumpPhoneWidget(
            tester,
            _screen(
              state: RentalRequestViewState(
                status: RentalRequestStatus.invalidDates,
                invalidDatesMessage: longError,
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
