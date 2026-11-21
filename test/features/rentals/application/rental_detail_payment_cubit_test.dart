import 'package:car_rental_mobile/src/dev_gallery/payment_fixture_data.dart';
import 'package:car_rental_mobile/src/dev_gallery/rental_fixture_data.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_failure.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_detail_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_list_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rentals_changes.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_failure.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_payment_repository.dart';
import '../../../support/fake_rental_repository.dart';

Rental _cancelledFrom(Rental rental) => Rental(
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
  paymentStatus: RentalPaymentStatus.cancelled,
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

  RentalDetailCubit build({int id = 1041}) => RentalDetailCubit(
    repository: repository,
    payments: payments,
    changes: changes,
    rentalId: id,
    clock: () => rentalFixtureToday,
  );

  group('payment on the detail (PAY-03)', () {
    test('a Requested rental reads no payment', () async {
      repository.onRental = (_) async => rentalRequested;
      final cubit = build();

      await cubit.load();

      expect(cubit.state.paymentPhase, RentalPaymentPhase.none);
      expect(payments.paymentCalls, 0);
      await cubit.close();
    });

    test('a Confirmed rental loads its payment summary', () async {
      repository.onRental = (_) async => rentalPayAuthorized;
      payments.onPayment = (_) async =>
          summaryOf(RentalPaymentStatus.authorized, amount: 145.5);
      final cubit = build();
      final phases = <RentalPaymentPhase>[];
      final subscription = cubit.stream.listen(
        (state) => phases.add(state.paymentPhase),
      );

      await cubit.load();
      await pumpEventQueue();
      await subscription.cancel();

      expect(phases, [
        RentalPaymentPhase.none,
        RentalPaymentPhase.loading,
        RentalPaymentPhase.loaded,
      ]);
      expect(cubit.state.payment?.status, RentalPaymentStatus.authorized);
      await cubit.close();
    });

    test('404 means not started and a failure means load failed', () async {
      repository.onRental = (_) async => rentalPayUnpaid;
      payments.onPayment = (_) =>
          paymentFailure(const PaymentNotFoundFailure());
      final cubit = build();
      await cubit.load();
      expect(cubit.state.paymentPhase, RentalPaymentPhase.notStarted);

      payments.onPayment = (_) =>
          paymentFailure(const PaymentUncertainFailure());
      await cubit.load();
      expect(cubit.state.paymentPhase, RentalPaymentPhase.failed);
      expect(cubit.state.phase, RentalDetailPhase.ready);
      await cubit.close();
    });

    test(
      'a silent refresh keeps the known summary when the read fails',
      () async {
        repository.onRental = (_) async => rentalPayAuthorized;
        payments.onPayment = (_) async =>
            summaryOf(RentalPaymentStatus.authorized);
        final cubit = build();
        await cubit.load();

        payments.onPayment = (_) =>
            paymentFailure(const PaymentUncertainFailure());
        await cubit.refresh();

        expect(cubit.state.paymentPhase, RentalPaymentPhase.loaded);
        expect(cubit.state.payment?.status, RentalPaymentStatus.authorized);
        await cubit.close();
      },
    );

    test('RNT-05 a change from the pay screen refreshes the detail', () async {
      repository.onRental = (_) async => rentalPayUnpaid;
      payments.onPayment = (_) async => summaryOf(RentalPaymentStatus.pending);
      final cubit = build();
      await cubit.load();

      repository.onRental = (_) async => rentalPayAuthorized;
      payments.onPayment = (_) async =>
          summaryOf(RentalPaymentStatus.authorized);
      changes.notify(source: Object());
      await pumpEventQueue();

      expect(cubit.state.rental?.paymentStatus, RentalPaymentStatus.authorized);
      expect(cubit.state.payment?.status, RentalPaymentStatus.authorized);
      await cubit.close();
    });
  });

  group('Confirmed cancel (D-18 D-25 PAY-07)', () {
    Future<RentalDetailCubit> loaded(
      Rental rental,
      RentalPaymentStatus? status,
    ) async {
      repository.onRental = (_) async => rental;
      payments.onPayment = status == null
          ? (_) => paymentFailure(const PaymentNotFoundFailure())
          : (_) async => summaryOf(status);
      final cubit = build();
      await cubit.load();
      return cubit;
    }

    test('the dialog states the outcome by payment status', () async {
      final cases = {
        RentalPaymentStatus.authorized: CancelPaymentOutcome.authorized,
        RentalPaymentStatus.captured: CancelPaymentOutcome.captured,
        RentalPaymentStatus.pending: CancelPaymentOutcome.unpaid,
        RentalPaymentStatus.failed: CancelPaymentOutcome.unpaid,
        RentalPaymentStatus.cancelled: CancelPaymentOutcome.unpaid,
      };
      for (final entry in cases.entries) {
        final cubit = await loaded(rentalPayUnpaid, entry.key);

        cubit.requestCancel();

        expect(
          cubit.state.cancel?.outcome,
          entry.value,
          reason: entry.key.name,
        );
        await cubit.close();
      }
      final none = await loaded(rentalPayUnpaid, null);
      none.requestCancel();
      expect(none.state.cancel?.outcome, CancelPaymentOutcome.unpaid);
      await none.close();
    });

    test(
      'cancel re-reads the rental and the payment, then posts once',
      () async {
        final cubit = await loaded(
          rentalPayAuthorized,
          RentalPaymentStatus.authorized,
        );
        cubit.requestCancel();
        final before = payments.paymentCalls;
        var cancelled = false;
        repository.onRental = (_) async => cancelled
            ? _cancelledFrom(rentalPayAuthorized)
            : rentalPayAuthorized;
        repository.onCancel = (_) async {
          cancelled = true;
          return _cancelledFrom(rentalPayAuthorized);
        };
        payments.onPayment = (_) async => summaryOf(
          cancelled
              ? RentalPaymentStatus.cancelled
              : RentalPaymentStatus.authorized,
        );
        var notified = 0;
        final subscription = changes.stream.listen((_) => notified++);

        await cubit.confirmCancel();
        await pumpEventQueue();
        await subscription.cancel();

        expect(repository.cancels, [1041]);
        expect(payments.paymentCalls, greaterThan(before + 1));
        expect(cubit.state.cancel, isNull);
        expect(cubit.state.rental?.status, RentalStatus.cancelled);
        expect(cubit.state.payment?.status, RentalPaymentStatus.cancelled);
        expect(notified, 1);
        await cubit.close();
      },
    );

    test('a payment that changed since the dialog opened asks again', () async {
      final cubit = await loaded(rentalPayUnpaid, RentalPaymentStatus.pending);
      cubit.requestCancel();
      expect(cubit.state.cancel?.outcome, CancelPaymentOutcome.unpaid);

      payments.onPayment = (_) async =>
          summaryOf(RentalPaymentStatus.authorized);
      await cubit.confirmCancel();

      expect(repository.cancels, isEmpty);
      expect(cubit.state.cancel?.step, RentalCancelStep.confirm);
      expect(cubit.state.cancel?.outcome, CancelPaymentOutcome.authorized);
      expect(cubit.state.payment?.status, RentalPaymentStatus.authorized);
      await cubit.close();
    });

    test('a failing payment read does not send the cancel', () async {
      final cubit = await loaded(rentalPayUnpaid, RentalPaymentStatus.pending);
      cubit.requestCancel();

      payments.onPayment = (_) =>
          paymentFailure(const PaymentUncertainFailure());
      await cubit.confirmCancel();

      expect(repository.cancels, isEmpty);
      expect(cubit.state.cancel?.step, RentalCancelStep.failed);
      await cubit.close();
    });

    test('D-25 a 402 PAYMENT_FAILED keeps the dialog and the rental', () async {
      final cubit = await loaded(
        rentalPayAuthorized,
        RentalPaymentStatus.authorized,
      );
      cubit.requestCancel();
      repository.onCancel = (_) =>
          rentalFailure(const RentalPaymentFailedFailure());

      await cubit.confirmCancel();
      await pumpEventQueue();

      expect(repository.cancels, [1041]);
      expect(cubit.state.cancel?.step, RentalCancelStep.failed);
      expect(cubit.state.cancel?.failure, isA<RentalPaymentFailedFailure>());
      expect(cubit.state.cancel?.outcome, CancelPaymentOutcome.authorized);
      expect(cubit.state.rental?.status, RentalStatus.confirmed);
      await cubit.close();
    });

    test('an unpaid Confirmed cancel posts once', () async {
      final cubit = await loaded(rentalPayUnpaid, null);
      cubit.requestCancel();
      repository.onCancel = (_) async => _cancelledFrom(rentalPayUnpaid);

      await cubit.confirmCancel();
      await pumpEventQueue();

      expect(repository.cancels, [1041]);
      await cubit.close();
    });

    test('a Requested rental confirmed meanwhile asks again', () async {
      repository.onRental = (_) async => rentalRequested;
      final cubit = build(id: 1042);
      await cubit.load();
      cubit.requestCancel();
      expect(cubit.state.cancel?.outcome, CancelPaymentOutcome.none);

      repository.onRental = (_) async => rentalPayUnpaid;
      payments.onPayment = (_) =>
          paymentFailure(const PaymentNotFoundFailure());
      await cubit.confirmCancel();

      expect(repository.cancels, isEmpty);
      expect(cubit.state.cancel?.step, RentalCancelStep.confirm);
      expect(cubit.state.cancel?.outcome, CancelPaymentOutcome.unpaid);
      await cubit.close();
    });
  });
}
