import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:car_rental_mobile/src/dev_gallery/rental_fixture_data.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_detail_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_list_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rentals_changes.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_failure.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_payment_repository.dart';
import '../../../support/fake_rental_repository.dart';

Rental _cancelled(Rental rental) => Rental(
  id: rental.id,
  car: rental.car,
  startDate: rental.startDate,
  endDate: rental.endDate,
  days: rental.days,
  dailyPrice: rental.dailyPrice,
  totalPrice: rental.totalPrice,
  currency: rental.currency,
  status: RentalStatus.cancelled,
  createTime: rental.createTime,
  cancelledBy: CancelledBy.customer,
);

void main() {
  late FakeRentalRepository repository;
  late FakePaymentRepository payments;
  late RentalsChanges changes;

  setUp(() {
    repository = FakeRentalRepository();
    payments = FakePaymentRepository();
    changes = RentalsChanges();
  });

  tearDown(() => changes.dispose());

  group('RentalListCubit', () {
    RentalListCubit build() => RentalListCubit(
      repository: repository,
      changes: changes,
      clock: () => rentalFixtureToday,
    );

    blocTest<RentalListCubit, RentalListState>(
      'RNT-08 load goes loading then ready with every rental',
      setUp: () => repository.onMine = () async => fixtureRentals,
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => [
        isA<RentalListState>().having(
          (s) => s.phase,
          'phase',
          RentalListPhase.loading,
        ),
        isA<RentalListState>()
            .having((s) => s.phase, 'phase', RentalListPhase.ready)
            .having((s) => s.rentals.length, 'rentals', fixtureRentals.length),
      ],
    );

    blocTest<RentalListCubit, RentalListState>(
      'a failing load shows the error and retry loads again',
      setUp: () =>
          repository.onMine = () => rentalFailure(const RentalNetworkFailure()),
      build: build,
      act: (cubit) async {
        await cubit.load();
        repository.onMine = () async => fixtureRentals;
        await cubit.load();
      },
      verify: (cubit) => expect(cubit.state.phase, RentalListPhase.ready),
      expect: () => [
        isA<RentalListState>().having(
          (s) => s.phase,
          'p',
          RentalListPhase.loading,
        ),
        isA<RentalListState>().having(
          (s) => s.phase,
          'p',
          RentalListPhase.failure,
        ),
        isA<RentalListState>().having(
          (s) => s.phase,
          'p',
          RentalListPhase.loading,
        ),
        isA<RentalListState>().having(
          (s) => s.phase,
          'p',
          RentalListPhase.ready,
        ),
      ],
    );

    test('RNT-08 tabs and counts are computed on the device', () async {
      repository.onMine = () async => fixtureRentals;
      final cubit = build();
      await cubit.load();

      cubit.selectTab(RentalTab.cancelled);

      expect(cubit.state.tab, RentalTab.cancelled);
      final counts = tabCounts(cubit.state.rentals, cubit.today);
      expect(counts[RentalTab.all], fixtureRentals.length);
      expect(
        rentalsForTab(cubit.state.rentals, RentalTab.cancelled, cubit.today),
        hasLength(counts[RentalTab.cancelled]!),
      );
      await cubit.close();
    });

    test('RNT-05 refresh keeps the data on a failed silent reload', () async {
      repository.onMine = () async => fixtureRentals;
      final cubit = build();
      await cubit.load();

      repository.onMine = () => rentalFailure(const RentalNetworkFailure());
      await cubit.refresh();

      expect(cubit.state.phase, RentalListPhase.ready);
      expect(cubit.state.rentals, isNotEmpty);

      repository.onMine = () async => [rentalRequested];
      await cubit.refresh();
      expect(cubit.state.rentals, hasLength(1));
      await cubit.close();
    });

    test(
      'RNT-05 a change from the request or detail flow reloads the list',
      () async {
        repository.onMine = () async => [rentalRequested];
        final cubit = build();
        await cubit.load();
        expect(repository.mineCalls, 1);

        repository.onMine = () async => fixtureRentals;
        changes.notify();
        await pumpEventQueue();

        expect(repository.mineCalls, 2);
        expect(cubit.state.rentals, hasLength(fixtureRentals.length));
        await cubit.close();
      },
    );

    test(
      'RNT-04 RNT-07 cancel confirms first and only for Requested',
      () async {
        repository.onMine = () async => fixtureRentals;
        final cubit = build();
        await cubit.load();

        cubit.requestCancel(rentalConfirmedPayable);
        expect(cubit.state.cancel, isNull);

        cubit.requestCancel(rentalRequested);
        expect(cubit.state.cancel?.step, RentalCancelStep.confirm);
        expect(repository.cancels, isEmpty);

        cubit.keepRental();
        expect(cubit.state.cancel, isNull);
        expect(repository.cancels, isEmpty);
        await cubit.close();
      },
    );

    test(
      'RNT-04 confirming cancels once, closes the dialog and reloads',
      () async {
        repository.onMine = () async => fixtureRentals;
        repository.onRental = (_) async => rentalRequested;
        repository.onCancel = (id) async => _cancelled(rentalRequested);
        final cubit = build();
        await cubit.load();
        cubit.requestCancel(rentalRequested);

        final steps = <RentalCancelStep?>[];
        final subscription = cubit.stream.listen(
          (s) => steps.add(s.cancel?.step),
        );
        final first = cubit.confirmCancel();
        await cubit.confirmCancel();
        await first;
        await pumpEventQueue();
        await subscription.cancel();

        expect(repository.cancels, [rentalRequested.id]);
        expect(steps.first, RentalCancelStep.cancelling);
        expect(cubit.state.cancel, isNull);
        expect(repository.mineCalls, 2);
        await cubit.close();
      },
    );

    test(
      'RNT-04 a failed cancel keeps the dialog with the failure and refreshes',
      () async {
        repository.onMine = () async => fixtureRentals;
        repository.onRental = (_) async => rentalRequested;
        repository.onCancel = (id) =>
            rentalFailure(const RentalCancelNotAllowedFailure());
        final cubit = build();
        await cubit.load();
        cubit.requestCancel(rentalRequested);

        await cubit.confirmCancel();
        await pumpEventQueue();

        expect(cubit.state.cancel?.step, RentalCancelStep.failed);
        expect(
          cubit.state.cancel?.failure,
          isA<RentalCancelNotAllowedFailure>(),
        );
        expect(repository.mineCalls, 2);

        cubit.keepRental();
        expect(cubit.state.cancel, isNull);
        await cubit.close();
      },
    );

    test(
      'M1 D-18 a stale Requested card is not cancelled once Confirmed',
      () async {
        repository.onMine = () async => [rentalRequested];
        final cubit = build();
        await cubit.load();
        cubit.requestCancel(rentalRequested);

        repository.onRental = (_) async => rentalConfirmedPayable;
        repository.onMine = () async => [rentalConfirmedPayable];
        await cubit.confirmCancel();
        await pumpEventQueue();

        expect(repository.cancels, isEmpty);
        expect(cubit.state.cancel?.step, RentalCancelStep.failed);
        expect(
          cubit.state.cancel?.failure,
          isA<RentalCancelNotAllowedFailure>(),
        );
        expect(cubit.state.rentals.single.status, RentalStatus.confirmed);
        await cubit.close();
      },
    );

    test('M6 an unexpected cancel error also reloads the list', () async {
      repository.onMine = () async => fixtureRentals;
      repository.onRental = (_) async => rentalRequested;
      repository.onCancel = (_) => Future.error(StateError('boom'));
      final cubit = build();
      await cubit.load();
      cubit.requestCancel(rentalRequested);

      await cubit.confirmCancel();
      await pumpEventQueue();

      expect(cubit.state.cancel?.step, RentalCancelStep.failed);
      expect(repository.mineCalls, 2);
      await cubit.close();
    });
  });

  group('RentalDetailCubit', () {
    RentalDetailCubit build({int id = 1042}) => RentalDetailCubit(
      repository: repository,
      payments: payments,
      changes: changes,
      rentalId: id,
      clock: () => rentalFixtureToday,
    );

    blocTest<RentalDetailCubit, RentalDetailState>(
      'RNT-03 load goes loading then ready',
      setUp: () => repository.onRental = (_) async => rentalRequested,
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => [
        isA<RentalDetailState>().having(
          (s) => s.phase,
          'p',
          RentalDetailPhase.loading,
        ),
        isA<RentalDetailState>()
            .having((s) => s.phase, 'p', RentalDetailPhase.ready)
            .having((s) => s.rental?.id, 'id', rentalRequested.id),
      ],
    );

    test('a missing rental is not found and a failure can retry', () async {
      repository.onRental = (_) => rentalFailure(const RentalNotFoundFailure());
      final cubit = build();
      await cubit.load();
      expect(cubit.state.phase, RentalDetailPhase.notFound);

      repository.onRental = (_) => rentalFailure(const RentalNetworkFailure());
      await cubit.load();
      expect(cubit.state.phase, RentalDetailPhase.failure);

      repository.onRental = (_) async => rentalRequested;
      await cubit.load();
      expect(cubit.state.phase, RentalDetailPhase.ready);
      await cubit.close();
    });

    test(
      'RNT-05 refresh updates the rental and keeps it on a silent failure',
      () async {
        repository.onRental = (_) async => rentalRequested;
        final cubit = build();
        await cubit.load();

        repository.onRental = (_) async => rentalConfirmedPayable;
        await cubit.refresh();
        expect(cubit.state.rental?.status, RentalStatus.confirmed);

        repository.onRental = (_) =>
            rentalFailure(const RentalNetworkFailure());
        await cubit.refresh();
        expect(cubit.state.phase, RentalDetailPhase.ready);
        expect(cubit.state.rental?.status, RentalStatus.confirmed);
        await cubit.close();
      },
    );

    test('RNT-07 D-18 a rental in use or returned offers no cancel', () async {
      for (final rental in [rentalInUse, rentalReturned]) {
        repository.onRental = (_) async => rental;
        final cubit = build();
        await cubit.load();

        cubit.requestCancel();

        expect(cubit.state.cancel, isNull);
        await cubit.close();
      }
    });

    test(
      'RNT-04 cancel confirms, sends once, shows the result and notifies',
      () async {
        repository.onRental = (_) async => rentalRequested;
        repository.onCancel = (_) async => _cancelled(rentalRequested);
        final cubit = build();
        await cubit.load();
        var notified = 0;
        final subscription = changes.stream.listen((_) => notified++);

        cubit.requestCancel();
        expect(cubit.state.cancel?.step, RentalCancelStep.confirm);
        expect(repository.cancels, isEmpty);

        repository.onRental = (_) async => repository.cancels.isEmpty
            ? rentalRequested
            : _cancelled(rentalRequested);
        final first = cubit.confirmCancel();
        await cubit.confirmCancel();
        await first;
        await pumpEventQueue();
        await subscription.cancel();

        expect(repository.cancels, [1042]);
        expect(cubit.state.cancel, isNull);
        expect(cubit.state.rental?.status, RentalStatus.cancelled);
        expect(notified, 1);
        expect(repository.rentalCalls, 3);
        await cubit.close();
      },
    );

    test('M1 D-18 a rental that moved on to in use is not cancelled', () async {
      repository.onRental = (_) async => rentalRequested;
      final cubit = build();
      await cubit.load();
      cubit.requestCancel();

      repository.onRental = (_) async => rentalInUse;
      await cubit.confirmCancel();

      expect(repository.cancels, isEmpty);
      expect(cubit.state.rental?.status, RentalStatus.inUse);
      expect(cubit.state.cancel?.step, RentalCancelStep.failed);
      expect(cubit.state.cancel?.failure, isA<RentalCancelNotAllowedFailure>());
      await cubit.close();
    });

    test('M1 a failing status check does not send the cancel', () async {
      repository.onRental = (_) async => rentalRequested;
      final cubit = build();
      await cubit.load();
      cubit.requestCancel();

      repository.onRental = (_) => rentalFailure(const RentalNetworkFailure());
      await cubit.confirmCancel();

      expect(repository.cancels, isEmpty);
      expect(cubit.state.cancel?.step, RentalCancelStep.failed);
      await cubit.close();
    });

    test(
      'M6 a refused cancel closes the dialog when the rental changed',
      () async {
        var calls = 0;
        repository.onRental = (_) async =>
            ++calls < 3 ? rentalRequested : rentalConfirmedPayable;
        repository.onCancel = (_) =>
            rentalFailure(const RentalCancelNotAllowedFailure());
        final cubit = build();
        await cubit.load();
        cubit.requestCancel();

        await cubit.confirmCancel();
        await pumpEventQueue();

        expect(cubit.state.cancel, isNull);
        expect(cubit.state.rental?.status, RentalStatus.confirmed);
        await cubit.close();
      },
    );

    test(
      'M6 a refused cancel keeps the dialog while the rental is Requested',
      () async {
        repository.onRental = (_) async => rentalRequested;
        repository.onCancel = (_) =>
            rentalFailure(const RentalCancelNotAllowedFailure());
        final cubit = build();
        await cubit.load();
        cubit.requestCancel();

        await cubit.confirmCancel();
        await pumpEventQueue();

        expect(cubit.state.cancel?.step, RentalCancelStep.failed);
        cubit.keepRental();
        expect(cubit.state.cancel, isNull);
        await cubit.close();
      },
    );
    test('keeping the rental never calls the API', () async {
      repository.onRental = (_) async => rentalRequested;
      final cubit = build();
      await cubit.load();
      cubit.requestCancel();

      cubit.keepRental();

      expect(repository.cancels, isEmpty);
      expect(cubit.state.cancel, isNull);
      unawaited(cubit.close());
    });
  });
}
