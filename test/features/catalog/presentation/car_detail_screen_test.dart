import 'package:car_rental_mobile/src/dev_gallery/cases/car-detail/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/catalog_fixture_data.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/availability_calendar.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_detail.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_status.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/price_preview.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/similar_car.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/availability_calendar_view.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/booking_card.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/car_detail_screen.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_copy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/phone_harness.dart';

const _topTexts = {
  'default': ['Toyota Corolla', r'$52.00'],
  'dates-selected': ['Toyota Corolla'],
  'range-unavailable': ['Toyota Corolla'],
  'signed-in': ['Toyota Corolla'],
  'price-loading': ['Toyota Corolla'],
  'price-failed': ['Toyota Corolla'],
  'car-unavailable': ['Toyota Corolla'],
  'loading': <String>[],
  'not-found': [CatalogCopy.notFoundTitle, CatalogCopy.browseAllCars],
  'error': [CatalogCopy.detailErrorTitle, CatalogCopy.detailTryAgain],
};

final _fullTexts = <String, List<String>>{
  'default': [
    CatalogCopy.specificationsTitle,
    CatalogCopy.descriptionTitle,
    CatalogCopy.availabilityTitle,
    'March 2027',
    CatalogCopy.bookTitle,
    CatalogCopy.startDate,
    CatalogCopy.endDate,
    CatalogCopy.loginToBookPrompt,
    CatalogCopy.loginToBook,
    CatalogCopy.similarTitle,
    'Honda Civic',
  ],
  'dates-selected': [
    'Mar 12, 2027',
    'Mar 15, 2027',
    CatalogCopy.rentalLine(4),
    CatalogCopy.priceAdjustments.toUpperCase(),
    'Early booking discount',
    '-10%',
    CatalogCopy.estimatedTotal,
    r'$196.56',
    CatalogCopy.save(r'$11.44'),
    CatalogCopy.chargedIn('USD'),
    CatalogCopy.loginToBook,
  ],
  'range-unavailable': [CatalogCopy.carBooked, 'Mar 14, 2027'],
  'signed-in': [
    CatalogCopy.requestRental,
    CatalogCopy.requestNote,
    CatalogCopy.estimatedTotal,
  ],
  'price-loading': ['Mar 12, 2027'],
  'price-failed': [CatalogCopy.chargedInFallback('USD'), r'$208.00'],
  'car-unavailable': [
    CatalogCopy.statusMessage(CarStatus.maintenance),
    CatalogCopy.similarTitle,
  ],
  'loading': <String>[],
  'not-found': [CatalogCopy.notFoundDescription],
  'error': [CatalogCopy.detailErrorDescription],
};

const _absent = <String, List<String>>{
  'default': [CatalogCopy.estimatedTotal, CatalogCopy.requestRental],
  'range-unavailable': [CatalogCopy.estimatedTotal],
  'signed-in': [CatalogCopy.loginToBook],
  'price-loading': [CatalogCopy.estimatedTotal],
  'car-unavailable': [CatalogCopy.startDate, CatalogCopy.loginToBook],
};

CarDetailViewState _state({
  CarDetail? car,
  AvailabilityCalendar? calendar,
  List<SimilarCar> similar = const [],
  PricePreview? price,
  PricePhase phase = PricePhase.none,
  bool signedIn = false,
}) {
  return CarDetailViewState(
    today: fixtureToday,
    car: car ?? fixtureCarDetail,
    calendar: calendar ?? fixtureCalendar(),
    startDate: DateTime(2027, 3, 12),
    endDate: DateTime(2027, 3, 15),
    pricePhase: phase,
    price: price,
    similar: similar,
    signedIn: signedIn,
  );
}

void main() {
  defineStateRenderTests(carDetailScreen, _topTexts);

  group('carDetail renders full content in a tall viewport', () {
    for (final state in carDetailScreen.states) {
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
              height: 5000,
            );
            expect(tester.takeException(), isNull);
            for (final text in _fullTexts[state.id] ?? const <String>[]) {
              expect(find.text(text), findsWidgets, reason: text);
            }
            for (final text in _absent[state.id] ?? const <String>[]) {
              expect(find.text(text), findsNothing, reason: text);
            }
          });
        }
      }
    }
  });

  group('stress', () {
    final longCar = CarDetail(
      id: 9,
      brand: 'Mercedes-Benz-AMG-Performance-Edition',
      model:
          'GT63SE-Performance-4MATIC-Plus-Shooting-Brake-Limited-Anniversary '
          'Edition with a very long trim description',
      productionYear: 2024,
      price: 9876543.21,
      currency: 'TRY',
      status: CarStatus.available,
      fuelType: 'Plug-in hybrid electric',
      transmissionType: 'Automatic dual clutch',
      seats: 7,
      kilometer: 1234567,
      color: 'Midnight metallic blue with pearl effect',
      notes: List.filled(40, 'A long description sentence.').join(' '),
    );
    final longPrice = PricePreview(
      basePrice: 9876543.21,
      baseTotalPrice: 296296296.3,
      finalPrice: 281481481.48,
      effectiveDailyPrice: 9382716.05,
      totalSavings: 14814814.82,
      combinedMultiplier: 0.95,
      rentalDays: 30,
      appliedModifiers: const [
        PriceModifier(
          strategyName: 'LONG',
          description:
              'A very long price adjustment description that keeps going '
              'across several lines on a narrow phone',
          multiplier: 0.95,
          isDiscount: true,
          formattedPercentage: '-5.00%',
        ),
      ],
    );
    final similar = [
      for (var i = 0; i < 8; i++)
        SimilarCar(
          id: i,
          brand: 'Mercedes-Benz-AMG-Performance-Edition',
          model: 'GT63SE-Performance-4MATIC-Plus-Shooting-Brake',
          productionYear: 2024,
          dailyRate: 9876543.21,
          totalPrice: 9876543.21,
          currency: 'TRY',
          bodyType: 'Shooting brake station wagon',
          similarityReasons: const [
            'Same body type and the same fuel type as this car',
            'Similar price',
          ],
        ),
    ];
    for (final scale in const [1.0, 1.5]) {
      for (final dark in const [false, true]) {
        for (final signedIn in const [false, true]) {
          testWidgets('long content scale $scale dark $dark in $signedIn', (
            tester,
          ) async {
            await pumpPhoneWidget(
              tester,
              carDetailBody(
                _state(
                  car: longCar,
                  similar: similar,
                  price: longPrice,
                  phase: PricePhase.ready,
                  signedIn: signedIn,
                ),
              ),
              textScale: scale,
              dark: dark,
              height: 9000,
            );
            expect(tester.takeException(), isNull);
          });
        }
      }
    }

    testWidgets('a six-row month and a month without data', (tester) async {
      final saturdayStart = AvailabilityCalendar(
        carId: 1,
        carName: 'x',
        month: '2027-05',
        carBlocked: false,
        days: [
          for (var d = 1; d <= 31; d++)
            DayAvailability(date: DateTime(2027, 5, d), available: d.isOdd),
        ],
      );
      await pumpPhoneWidget(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: AvailabilityCalendarView(
              calendar: saturdayStart,
              today: fixtureToday,
              onMonthChange: (_) {},
            ),
          ),
        ),
        textScale: 1.5,
        height: 1600,
      );
      expect(tester.takeException(), isNull);
      await pumpPhoneWidget(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: AvailabilityCalendarView(
              calendar: const AvailabilityCalendar(
                carId: 1,
                carName: 'x',
                month: '2027-04',
                carBlocked: false,
                days: [],
              ),
              today: fixtureToday,
              onMonthChange: (_) {},
            ),
          ),
        ),
      );
      expect(find.text(CatalogCopy.calendarEmpty), findsOneWidget);
    });
  });

  group('calendar navigation', () {
    Future<List<String>> pumpMonth(WidgetTester tester, String month) async {
      final changes = <String>[];
      await pumpPhoneWidget(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: AvailabilityCalendarView(
              calendar: AvailabilityCalendar(
                carId: 1,
                carName: 'x',
                month: month,
                carBlocked: false,
                days: const [],
              ),
              today: fixtureToday,
              onMonthChange: changes.add,
            ),
          ),
        ),
        height: 900,
      );
      return changes;
    }

    testWidgets('the current month cannot go back', (tester) async {
      final changes = await pumpMonth(tester, '2027-03');
      await tester.tap(find.byTooltip(CatalogCopy.previousMonth));
      await tester.tap(find.byTooltip(CatalogCopy.nextMonth));
      expect(changes, ['2027-04']);
      expect(find.text(CatalogCopy.calendarLimit), findsNothing);
    });

    testWidgets('three months ahead is the limit', (tester) async {
      final changes = await pumpMonth(tester, '2027-06');
      await tester.tap(find.byTooltip(CatalogCopy.nextMonth));
      await tester.tap(find.byTooltip(CatalogCopy.previousMonth));
      expect(changes, ['2027-05']);
      expect(find.text(CatalogCopy.calendarLimit), findsOneWidget);
    });
  });

  group('actions', () {
    testWidgets('guest and signed-in actions call their callbacks', (
      tester,
    ) async {
      var logins = 0;
      var requests = 0;
      Widget screen({required bool signedIn}) => CarDetailScreen(
        state: _state(
          price: fixturePricePreview,
          phase: PricePhase.ready,
          signedIn: signedIn,
        ),
        onBack: () {},
        onRetry: () {},
        onBrowseCars: () {},
        onMonthChange: (_) {},
        onPickStart: () {},
        onPickEnd: () {},
        onLogin: () => logins++,
        onRequestRental: () => requests++,
        onOpenSimilar: (_) {},
      );
      await pumpPhoneWidget(tester, screen(signedIn: false), height: 5000);
      await tester.tap(find.text(CatalogCopy.loginToBook));
      await pumpPhoneWidget(tester, screen(signedIn: true), height: 5000);
      await tester.tap(find.text(CatalogCopy.requestRental));
      expect(logins, 1);
      expect(requests, 1);
    });
  });
}
