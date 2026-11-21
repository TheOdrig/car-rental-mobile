import 'dart:async';

import 'package:car_rental_mobile/src/dev_gallery/catalog_fixture_data.dart';
import 'package:car_rental_mobile/src/features/catalog/application/car_detail_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/price_preview.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_catalog_repository.dart';

PricePreview _price(double total) => PricePreview(
  basePrice: 52,
  baseTotalPrice: total,
  finalPrice: total,
  effectiveDailyPrice: 52,
  totalSavings: 0,
  combinedMultiplier: 1,
  rentalDays: 4,
);

void main() {
  late FakeCatalogRepository repository;
  late CarDetailCubit cubit;

  setUp(() {
    repository = FakeCatalogRepository();
    cubit = CarDetailCubit(
      repository: repository,
      carId: 101,
      clock: () => DateTime(2027, 3, 10, 15, 30),
    );
  });

  tearDown(() => cubit.close());

  Future<void> loaded() async {
    await cubit.load();
    await Future<void>.delayed(Duration.zero);
  }

  group('loading', () {
    test(
      'CAT-03 CAT-04 load fetches the car, calendar and similar cars',
      () async {
        final phases = <CarDetailPhase>[];
        final subscription = cubit.stream.listen((s) => phases.add(s.phase));

        await loaded();
        await pumpEventQueue();
        await subscription.cancel();

        expect(phases.first, CarDetailPhase.loading);
        expect(phases.skip(1), everyElement(CarDetailPhase.ready));
        expect(cubit.state.car?.name, 'Toyota Corolla');
        expect(cubit.state.month, '2027-03');
        expect(cubit.state.calendar?.days, hasLength(31));
        expect(cubit.state.similar, isNotEmpty);
      },
    );

    test(
      'CAT-04 the booking window is prefetched, three months ahead',
      () async {
        await loaded();

        expect(repository.calendarMonths.toSet(), {
          '2027-03',
          '2027-04',
          '2027-05',
          '2027-06',
        });
        expect(
          cubit.state.calendars.keys.toSet(),
          repository.calendarMonths.toSet(),
        );
      },
    );

    test('a 404 is not found and any other failure is a failure', () async {
      repository.onCar = (_) => notFound();
      await cubit.load();
      expect(cubit.state.phase, CarDetailPhase.notFound);

      repository.onCar = (_) => networkDown();
      await cubit.load();
      expect(cubit.state.phase, CarDetailPhase.failure);

      repository.onCar = null;
      await loaded();
      expect(cubit.state.phase, CarDetailPhase.ready);
    });

    test('calendar and similar failures do not fail the page', () async {
      repository
        ..onCalendar = ((_, _) => networkDown())
        ..onSimilar = ((_) => networkDown());

      await loaded();

      expect(cubit.state.phase, CarDetailPhase.ready);
      expect(cubit.state.calendar, isNull);
      expect(cubit.state.similar, isEmpty);
    });
  });

  group('calendar months', () {
    test(
      'changeMonth shows a loaded month and ignores months outside the window',
      () async {
        await loaded();

        await cubit.changeMonth('2027-04');
        expect(cubit.state.month, '2027-04');
        expect(cubit.state.calendar?.month, '2027-04');

        await cubit.changeMonth('2027-07');
        await cubit.changeMonth('2027-02');
        expect(cubit.state.month, '2027-04');
      },
    );

    test('changeMonth loads a month that was not prefetched', () async {
      repository.onCalendar = (_, month) async {
        if (month == '2027-05') throw Exception('slow day');
        return monthCalendar(month);
      };
      await loaded();
      expect(cubit.state.calendars.containsKey('2027-05'), isFalse);

      repository.onCalendar = null;
      await cubit.changeMonth('2027-05');

      expect(cubit.state.month, '2027-05');
    });
  });

  group('range and price', () {
    test('CAT-05 a valid range requests the preview and shows it', () async {
      await loaded();
      final phases = <PriceLoadPhase>[];
      final subscription = cubit.stream.listen((s) => phases.add(s.pricePhase));

      await cubit.selectRange(DateTime(2027, 3, 12), DateTime(2027, 3, 15));
      await pumpEventQueue();
      await subscription.cancel();

      expect(phases.last, PriceLoadPhase.ready);
      expect(phases, contains(PriceLoadPhase.loading));
      expect(cubit.state.price, fixturePricePreview);
      expect(cubit.state.startDate, DateTime(2027, 3, 12));
      expect(cubit.state.endDate, DateTime(2027, 3, 15));
      expect(repository.priceRequests.single, (
        DateTime(2027, 3, 12),
        DateTime(2027, 3, 15),
      ));
    });

    test(
      'CAT-04 a range over booked days is flagged and never priced',
      () async {
        await loaded();

        await cubit.selectRange(DateTime(2027, 3, 14), DateTime(2027, 3, 18));

        expect(cubit.state.rangeUnavailable, isTrue);
        expect(cubit.state.pricePhase, PriceLoadPhase.none);
        expect(cubit.state.price, isNull);
        expect(repository.priceRequests, isEmpty);
        expect(cubit.requestRental(), isFalse);
      },
    );

    test(
      'a range across months checks the booked days of the next month',
      () async {
        repository.onCalendar = (_, month) async =>
            monthCalendar(month, booked: month == '2027-04' ? {1} : const {});
        await loaded();

        await cubit.selectRange(DateTime(2027, 3, 30), DateTime(2027, 4, 2));

        expect(cubit.state.rangeUnavailable, isTrue);
      },
    );

    test('a past start or a reversed range is ignored', () async {
      await loaded();

      await cubit.selectRange(DateTime(2027, 3, 9), DateTime(2027, 3, 12));
      await cubit.selectRange(DateTime(2027, 3, 15), DateTime(2027, 3, 12));

      expect(cubit.state.startDate, isNull);
      expect(repository.priceRequests, isEmpty);
    });

    test('today is selectable', () async {
      await loaded();

      await cubit.selectRange(DateTime(2027, 3, 10), DateTime(2027, 3, 11));

      expect(cubit.state.startDate, DateTime(2027, 3, 10));
      expect(cubit.state.pricePhase, PriceLoadPhase.ready);
    });

    test('a stale price response is ignored', () async {
      await loaded();
      final first = Completer<PricePreview>();
      repository.onPrice = (_, start, _) {
        if (start == DateTime(2027, 3, 12)) return first.future;
        return Future.value(_price(300));
      };

      final slow = cubit.selectRange(
        DateTime(2027, 3, 12),
        DateTime(2027, 3, 15),
      );
      await Future<void>.delayed(Duration.zero);
      await cubit.selectRange(DateTime(2027, 3, 20), DateTime(2027, 3, 22));
      first.complete(_price(111));
      await slow;

      expect(cubit.state.price?.finalPrice, 300);
      expect(cubit.state.startDate, DateTime(2027, 3, 20));
      expect(cubit.state.pricePhase, PriceLoadPhase.ready);
    });

    test('a stale failure does not replace a newer ready price', () async {
      await loaded();
      final first = Completer<PricePreview>();
      repository.onPrice = (_, start, _) {
        if (start == DateTime(2027, 3, 12)) return first.future;
        return Future.value(_price(300));
      };

      final slow = cubit.selectRange(
        DateTime(2027, 3, 12),
        DateTime(2027, 3, 15),
      );
      await Future<void>.delayed(Duration.zero);
      await cubit.selectRange(DateTime(2027, 3, 20), DateTime(2027, 3, 22));
      first.completeError(Exception('late'));
      await slow;

      expect(cubit.state.pricePhase, PriceLoadPhase.ready);
      expect(cubit.state.price?.finalPrice, 300);
    });

    test(
      'CAT-05 a failed preview falls back to the daily rate times days',
      () async {
        await loaded();
        repository.onPrice = (_, _, _) => networkDown();

        await cubit.selectRange(DateTime(2027, 3, 12), DateTime(2027, 3, 15));

        expect(cubit.state.pricePhase, PriceLoadPhase.failed);
        expect(cubit.state.price?.rentalDays, 4);
        expect(cubit.state.price?.finalPrice, 208);
        expect(cubit.state.price?.totalSavings, 0);
      },
    );

    test('a car that is not bookable never requests a price', () async {
      repository.onCar = (_) async => fixtureCarDetailMaintenance;
      await loaded();

      await cubit.selectRange(DateTime(2027, 3, 12), DateTime(2027, 3, 15));

      expect(repository.priceRequests, isEmpty);
      expect(cubit.state.pricePhase, PriceLoadPhase.none);
    });
  });

  group('request rental entry', () {
    test('missing dates are reported on both fields', () async {
      await loaded();

      expect(cubit.requestRental(), isFalse);

      expect(cubit.state.startRequired, isTrue);
      expect(cubit.state.endRequired, isTrue);
    });

    test('a valid range passes and clears the errors', () async {
      await loaded();
      cubit.requestRental();

      await cubit.selectRange(DateTime(2027, 3, 12), DateTime(2027, 3, 15));

      expect(cubit.state.startRequired, isFalse);
      expect(cubit.requestRental(), isTrue);
    });
  });

  group('picker support', () {
    test('isBooked and firstBookedAfter read the loaded calendars', () async {
      await loaded();

      expect(cubit.state.isBooked(DateTime(2027, 3, 16)), isTrue);
      expect(cubit.state.isBooked(DateTime(2027, 3, 12)), isFalse);
      expect(
        cubit.state.firstBookedAfter(
          DateTime(2027, 3, 12),
          cubit.lastSelectable,
        ),
        DateTime(2027, 3, 16),
      );
      expect(cubit.firstSelectable, DateTime(2027, 3, 10));
      expect(cubit.lastSelectable, DateTime(2027, 6, 30));
    });
  });
}
