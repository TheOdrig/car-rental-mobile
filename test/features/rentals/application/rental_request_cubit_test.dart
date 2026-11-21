import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:car_rental_mobile/src/dev_gallery/catalog_fixture_data.dart';
import 'package:car_rental_mobile/src/dev_gallery/rental_fixture_data.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/catalog_failure.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_request_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rentals_changes.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_failure.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_catalog_repository.dart';
import '../../../support/fake_rental_repository.dart';

final _now = DateTime.utc(2027, 3, 10, 12);
final _start = DateTime(2027, 3, 12);
final _end = DateTime(2027, 3, 15);

Rental _created({
  int id = 1042,
  int carId = 101,
  DateTime? start,
  DateTime? end,
  DateTime? createTime,
  RentalStatus status = RentalStatus.requested,
}) {
  final base = rentalRequested;
  return Rental(
    id: id,
    car: RentalCar(id: carId, brand: 'Toyota', model: 'Corolla'),
    startDate: start ?? _start,
    endDate: end ?? _end,
    days: base.days,
    dailyPrice: base.dailyPrice,
    totalPrice: base.totalPrice,
    currency: base.currency,
    status: status,
    createTime: createTime ?? _now,
  );
}

void main() {
  late FakeCatalogRepository catalog;
  late FakeRentalRepository rentals;
  late RentalsChanges changes;
  var changeSignals = 0;
  late StreamSubscription<void> changeSubscription;

  setUp(() {
    catalog = FakeCatalogRepository();
    rentals = FakeRentalRepository();
    changes = RentalsChanges();
    changeSignals = 0;
    changeSubscription = changes.stream.listen((_) => changeSignals++);
  });

  tearDown(() async {
    await changeSubscription.cancel();
    await changes.dispose();
  });

  RentalRequestCubit build({
    DateTime? start,
    DateTime? end,
    bool noDates = false,
    int carId = 101,
  }) {
    return RentalRequestCubit(
      catalog: catalog,
      rentals: rentals,
      changes: changes,
      carId: carId,
      start: noDates ? null : start ?? _start,
      end: noDates ? null : end ?? _end,
      clock: () => _now,
    );
  }

  group('loading and date rules (CAT-05 CAT-09 D-16)', () {
    blocTest<RentalRequestCubit, RentalRequestState>(
      'loads the car and the price preview for the route dates',
      build: build,
      act: (cubit) => cubit.load(),
      verify: (cubit) {
        expect(cubit.state.phase, RentalRequestPhase.ready);
        expect(cubit.state.car?.name, 'Toyota Corolla');
        expect(cubit.state.pricePhase, RentalPricePhase.ready);
        expect(cubit.state.price?.finalPrice, 196.56);
        expect(catalog.priceRequests.single, (_start, _end));
        expect(cubit.state.canSubmit, isTrue);
      },
    );

    test('missing dates stop before any request', () async {
      final cubit = build(noDates: true);
      await cubit.load();

      expect(cubit.state.phase, RentalRequestPhase.missingDates);
      expect(catalog.carRequests, 0);
      await cubit.close();
    });

    final invalid = <String, (DateTime, DateTime, DateIssue)>{
      'start in the past': (
        DateTime(2027, 3, 9),
        DateTime(2027, 3, 12),
        DateIssue.startInPast,
      ),
      'end not after start': (_start, _start, DateIssue.endBeforeStart),
      'end before start': (
        DateTime(2027, 3, 14),
        DateTime(2027, 3, 12),
        DateIssue.endBeforeStart,
      ),
      'more than 30 days': (
        DateTime(2027, 3, 12),
        DateTime(2027, 4, 11),
        DateIssue.tooLong,
      ),
      'more than 180 days ahead': (
        DateTime(2027, 9, 7),
        DateTime(2027, 9, 9),
        DateIssue.tooFarAhead,
      ),
    };
    invalid.forEach((name, spec) {
      test('invalid dates: $name', () async {
        final cubit = build(start: spec.$1, end: spec.$2);
        await cubit.load();

        expect(cubit.state.phase, RentalRequestPhase.invalidDates);
        expect(cubit.state.dateIssue, spec.$3);
        expect(catalog.carRequests, 0);
        await cubit.close();
      });
    });

    test(
      'exactly 30 days and today are accepted, 180 days ahead too',
      () async {
        for (final range in [
          (DateTime(2027, 3, 10), DateTime(2027, 3, 11)),
          (DateTime(2027, 3, 12), DateTime(2027, 4, 10)),
          (DateTime(2027, 9, 6), DateTime(2027, 9, 8)),
        ]) {
          final cubit = build(start: range.$1, end: range.$2);
          await cubit.load();
          expect(cubit.state.phase, RentalRequestPhase.ready, reason: '$range');
          await cubit.close();
        }
      },
    );

    test('a missing car is not found, a failing car load can retry', () async {
      catalog.onCar = (_) => notFound();
      final cubit = build();
      await cubit.load();
      expect(cubit.state.phase, RentalRequestPhase.carNotFound);

      catalog.onCar = (_) => networkDown();
      await cubit.load();
      expect(cubit.state.phase, RentalRequestPhase.loadFailed);

      catalog.onCar = null;
      await cubit.load();
      expect(cubit.state.phase, RentalRequestPhase.ready);
      await cubit.close();
    });

    test(
      'D-16 a 400 price preview blocks submit and shows no estimate',
      () async {
        catalog.onPrice = (_, _, _) =>
            Future.error(const CatalogValidationFailure());
        final cubit = build();
        await cubit.load();

        expect(cubit.state.failure, isA<RentalDatesUnavailableFailure>());
        expect(cubit.state.price, isNull);
        expect(cubit.state.canSubmit, isFalse);
        await cubit.close();
      },
    );

    test(
      'a network failure on the preview falls back to the daily rate',
      () async {
        catalog.onPrice = (_, _, _) => networkDown();
        final cubit = build();
        await cubit.load();

        expect(cubit.state.pricePhase, RentalPricePhase.failed);
        expect(cubit.state.price?.finalPrice, 208);
        expect(cubit.state.canSubmit, isTrue);
        await cubit.close();
      },
    );

    test('a car that is not available cannot be submitted', () async {
      catalog.onCar = (_) => Future.value(fixtureCarDetailMaintenance);
      final cubit = build();
      await cubit.load();

      expect(cubit.state.isBlocked, isTrue);
      expect(cubit.state.canSubmit, isFalse);
      await cubit.submit();
      expect(rentals.requests, isEmpty);
      await cubit.close();
    });

    test('submit waits for the price preview', () async {
      final gate = Completer<void>();
      catalog.onPrice = (_, _, _) async {
        await gate.future;
        return fixturePricePreview;
      };
      final cubit = build();
      final loading = cubit.load();
      await pumpEventQueue();

      expect(cubit.state.canSubmit, isFalse);
      await cubit.submit();
      expect(rentals.requests, isEmpty);

      gate.complete();
      await loading;
      expect(cubit.state.canSubmit, isTrue);
      await cubit.close();
    });
  });

  group('submit (RNT-01 RNT-06)', () {
    test('sends the draft with the note and shows success', () async {
      rentals.onRequest = (_) async => _created();
      final cubit = build();
      await cubit.load();
      cubit.setNotes('Noon pickup');

      final phases = <RentalSubmitStep>[];
      final subscription = cubit.stream.listen((s) => phases.add(s.submit));
      await cubit.submit();
      await pumpEventQueue();
      await subscription.cancel();

      final draft = rentals.requests.single;
      expect(draft.carId, 101);
      expect(draft.startDate, _start);
      expect(draft.endDate, _end);
      expect(draft.notes, 'Noon pickup');
      expect(phases, [RentalSubmitStep.submitting, RentalSubmitStep.success]);
      expect(cubit.state.createdRental?.id, 1042);
      await pumpEventQueue();
      expect(changeSignals, 1);
      await cubit.close();
    });

    test('a second submit while sending is ignored', () async {
      final gate = Completer<Rental>();
      rentals.onRequest = (_) => gate.future;
      final cubit = build();
      await cubit.load();

      final first = cubit.submit();
      await cubit.submit();
      expect(rentals.requests, hasLength(1));

      gate.complete(_created());
      await first;
      await cubit.submit();
      expect(rentals.requests, hasLength(1));
      await cubit.close();
    });

    final mapped = <String, RentalFailure>{
      'open limit': const RentalOpenLimitFailure(limit: 3),
      'too long': const RentalTooLongFailure(days: 30),
      'too far ahead': const RentalTooFarAheadFailure(days: 180),
      'start in the past': const RentalStartInPastFailure(),
      'end before start': const RentalEndBeforeStartFailure(),
      'rate limited': const RentalRateLimitedFailure(retryAfterSeconds: 45),
      'network': const RentalNetworkFailure(),
      'unknown': const RentalUnknownFailure(statusCode: 500),
    };
    mapped.forEach((name, failure) {
      test(
        '$name returns to idle with the failure and allows a resend',
        () async {
          rentals.onRequest = (_) => rentalFailure(failure);
          final cubit = build();
          await cubit.load();

          await cubit.submit();

          expect(cubit.state.submit, RentalSubmitStep.idle);
          expect(cubit.state.failure, failure);
          expect(cubit.state.canSubmit, isTrue);
          expect(changeSignals, 0);
          await cubit.close();
        },
      );
    });

    test('dates taken and car unavailable block the button', () async {
      for (final failure in <RentalFailure>[
        const RentalDatesUnavailableFailure(),
        const RentalCarUnavailableFailure(carStatus: 'maintenance'),
      ]) {
        rentals.onRequest = (_) => rentalFailure(failure);
        final cubit = build();
        await cubit.load();
        await cubit.submit();

        expect(cubit.state.submit, RentalSubmitStep.idle);
        expect(cubit.state.isBlocked, isTrue);
        expect(cubit.state.canSubmit, isFalse);
        await cubit.close();
      }
    });

    test('notes cannot change while sending', () async {
      final gate = Completer<Rental>();
      rentals.onRequest = (_) => gate.future;
      final cubit = build();
      await cubit.load();
      cubit.setNotes('before');

      final sending = cubit.submit();
      cubit.setNotes('after');
      expect(cubit.state.notes, 'before');

      gate.complete(_created());
      await sending;
      await cubit.close();
    });
  });

  group('uncertain write (RNT-01)', () {
    Future<RentalRequestCubit> uncertain({
      Future<List<Rental>> Function()? mine,
    }) async {
      rentals.onMine = mine;
      rentals.onRequest = (_) => rentalFailure(const RentalUncertainFailure());
      final cubit = build();
      await cubit.load();
      await cubit.submit();
      return cubit;
    }

    test(
      'goes uncertain, is never retried and keeps the button paused',
      () async {
        final cubit = await uncertain();

        expect(cubit.state.submit, RentalSubmitStep.uncertain);
        expect(cubit.state.canSubmit, isFalse);
        await cubit.submit();
        await cubit.reconcile();
        await cubit.reconcile();
        expect(rentals.requests, hasLength(1));
        await cubit.close();
      },
    );

    test(
      'reconciles through my rentals and shows success when a match exists',
      () async {
        final cubit = await uncertain(
          mine: () async => [
            _created(id: 7, carId: 999),
            _created(
              id: 1043,
              createTime: _now.add(const Duration(seconds: 3)),
            ),
          ],
        );

        expect(cubit.state.submit, RentalSubmitStep.success);
        expect(cubit.state.createdRental?.id, 1043);
        expect(rentals.mineCalls, 1);
        expect(rentals.requests, hasLength(1));
        await pumpEventQueue();
        expect(changeSignals, 1);
        await cubit.close();
      },
    );

    test('stays uncertain when the rentals do not match', () async {
      final cubit = await uncertain(
        mine: () async => [
          _created(id: 1, carId: 999),
          _created(id: 2, start: DateTime(2027, 3, 13)),
          _created(id: 3, end: DateTime(2027, 3, 16)),
          _created(id: 4, status: RentalStatus.cancelled),
          _created(id: 5, createTime: _now.subtract(const Duration(days: 2))),
        ],
      );

      expect(cubit.state.submit, RentalSubmitStep.uncertain);
      expect(cubit.state.createdRental, isNull);
      await cubit.close();
    });

    test(
      'stays uncertain when the check itself fails and can check again',
      () async {
        var calls = 0;
        final cubit = await uncertain(
          mine: () async {
            calls++;
            if (calls == 1) throw const RentalNetworkFailure();
            return [_created(id: 1044)];
          },
        );
        expect(cubit.state.submit, RentalSubmitStep.uncertain);

        await cubit.reconcile();

        expect(cubit.state.submit, RentalSubmitStep.success);
        expect(cubit.state.createdRental?.id, 1044);
        expect(rentals.requests, hasLength(1));
        await cubit.close();
      },
    );

    test('reconcile does nothing unless the write is uncertain', () async {
      rentals.onRequest = (_) async => _created();
      final cubit = build();
      await cubit.load();
      await cubit.reconcile();
      await cubit.submit();
      await cubit.reconcile();

      expect(rentals.mineCalls, 0);
      await cubit.close();
    });
  });
}
