import 'dart:async';

import 'package:car_rental_mobile/src/dev_gallery/payment_fixture_data.dart';
import 'package:car_rental_mobile/src/dev_gallery/rental_fixture_data.dart';
import 'package:car_rental_mobile/src/features/payments/application/pay_rental_cubit.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_failure.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_sheet_gateway.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rentals_changes.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_failure.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_payment_repository.dart';
import '../../../support/fake_payment_sheet_gateway.dart';
import '../../../support/fake_rental_repository.dart';

void main() {
  late FakePaymentRepository payments;
  late FakeRentalRepository rentals;
  late FakePaymentSheetGateway gateway;
  late RentalsChanges changes;
  late DateTime now;
  late List<Duration> delays;
  late int changeEvents;
  late StreamSubscription<Object?> subscription;

  setUp(() {
    payments = FakePaymentRepository();
    rentals = FakeRentalRepository()..onRental = (_) async => rentalPayUnpaid;
    gateway = FakePaymentSheetGateway();
    changes = RentalsChanges();
    now = DateTime(2027, 3, 10, 12);
    delays = [];
    changeEvents = 0;
    subscription = changes.stream.listen((_) => changeEvents++);
  });

  tearDown(() async {
    await subscription.cancel();
    await changes.dispose();
  });

  PayRentalCubit build() {
    final cubit = PayRentalCubit(
      payments: payments,
      rentals: rentals,
      gateway: gateway,
      changes: changes,
      rentalId: 1041,
      clock: () => now,
      delay: (duration) async {
        delays.add(duration);
        now = now.add(duration);
      },
    );
    addTearDown(cubit.close);
    return cubit;
  }

  void intentIs(PaymentIntent intent) =>
      payments.onIntent = (_) async => intent;

  void statuses(List<Object> results) {
    var index = 0;
    payments.onPayment = (_) {
      final next = results[index < results.length ? index : results.length - 1];
      index++;
      return switch (next) {
        final PaymentSummary summary => Future.value(summary),
        final PaymentFailure failure => Future.error(failure),
        _ => throw StateError('bad fake result'),
      };
    };
  }

  PaymentSummary pending() => summaryOf(RentalPaymentStatus.pending);
  PaymentSummary authorized() => summaryOf(RentalPaymentStatus.authorized);

  group('prepare', () {
    test('PAY-01 a pending intent with a test key is ready to pay', () async {
      intentIs(intentOf());
      final cubit = build();

      await cubit.prepare();

      expect(cubit.state.step, PayStep.ready);
      expect(cubit.state.intent?.amount, 356);
      expect(cubit.state.payBy, rentalPayUnpaid.paymentDueBy);
      expect(payments.intentCalls, 1);
      expect(gateway.requests, isEmpty);
    });

    test(
      'D-23 an AUTHORIZED intent skips the sheet and never simulates success',
      () async {
        intentIs(intentOf(status: RentalPaymentStatus.authorized, key: null));
        final cubit = build();

        await cubit.prepare();

        await pumpEventQueue();

        expect(cubit.state.step, PayStep.authorized);
        expect(gateway.requests, isEmpty);
        expect(payments.paymentCalls, 0);
        expect(changeEvents, 1);
      },
    );

    test('D-23 a CAPTURED intent skips the sheet too', () async {
      intentIs(intentOf(status: RentalPaymentStatus.captured, key: ''));
      final cubit = build();

      await cubit.prepare();

      expect(cubit.state.step, PayStep.authorized);
      expect(gateway.requests, isEmpty);
    });

    test(
      'a rental whose payment is already secured skips the intent',
      () async {
        rentals.onRental = (_) async => rentalPayAuthorized;
        final cubit = build();

        await cubit.prepare();

        expect(cubit.state.step, PayStep.authorized);
        expect(payments.intentCalls, 0);
      },
    );

    test(
      'D-04 D-23 an unsecured intent without a pk_test_ key is config-missing',
      () async {
        for (final key in [
          null,
          '',
          'pk_live_abc',
          'sk_test_abc',
          'pk_test_',
        ]) {
          intentIs(intentOf(key: key));
          final cubit = build();

          await cubit.prepare();

          expect(cubit.state.step, PayStep.blocked, reason: '$key');
          expect(cubit.state.block, PayBlockReason.configMissing);
          expect(gateway.requests, isEmpty);
        }
      },
    );

    test('a CANCELLED intent shows the earlier attempt as cancelled', () async {
      intentIs(intentOf(status: RentalPaymentStatus.cancelled));
      final cubit = build();

      await cubit.prepare();

      expect(cubit.state.step, PayStep.attemptCancelled);
    });

    test('PAY-06 the window and deadline codes get their own blocks', () async {
      final cubit = build();
      payments.onIntent = (_) => paymentFailure(
        PaymentWindowNotOpenFailure(opensOn: DateTime(2027, 3, 15)),
      );
      await cubit.prepare();
      expect(cubit.state.block, PayBlockReason.windowNotOpen);
      expect(cubit.state.opensOn, DateTime(2027, 3, 15));

      payments.onIntent = (_) =>
          paymentFailure(const PaymentDeadlinePassedFailure());
      await cubit.prepare();
      expect(cubit.state.block, PayBlockReason.deadlinePassed);

      payments.onIntent = (_) =>
          paymentFailure(const PaymentNotConfirmedFailure());
      await cubit.prepare();
      expect(cubit.state.block, PayBlockReason.notConfirmed);

      payments.onIntent = (_) => paymentFailure(const PaymentNotFoundFailure());
      await cubit.prepare();
      expect(cubit.state.block, PayBlockReason.notFound);

      payments.onIntent = (_) =>
          paymentFailure(const PaymentUnavailableFailure());
      await cubit.prepare();
      expect(cubit.state.block, PayBlockReason.unavailable);

      payments.onIntent = (_) => paymentFailure(
        const PaymentRateLimitedFailure(retryAfterSeconds: 30),
      );
      await cubit.prepare();
      expect(cubit.state.block, PayBlockReason.rateLimited);
      expect(cubit.state.retryAfterSeconds, 30);
    });

    test(
      'D-24 a 409 re-reads the rental: cancelled shows Rental Cancelled',
      () async {
        payments.onIntent = (_) =>
            paymentFailure(const PaymentConflictFailure());
        var reads = 0;
        rentals.onRental = (_) async =>
            ++reads == 1 ? rentalPayUnpaid : rentalPayCancelledReleased;
        final cubit = build();

        await cubit.prepare();

        expect(cubit.state.block, PayBlockReason.rentalCancelled);
        expect(reads, 2);
        expect(changeEvents, 1);
      },
    );

    test('D-26 a 409 with a secured rental shows Already paid', () async {
      payments.onIntent = (_) => paymentFailure(const PaymentConflictFailure());
      var reads = 0;
      rentals.onRental = (_) async =>
          ++reads == 1 ? rentalPayUnpaid : rentalPayAuthorized;
      final cubit = build();

      await cubit.prepare();

      expect(cubit.state.block, PayBlockReason.alreadyPaid);
    });

    test('D-26 a 409 whose payment reads secured shows Already paid', () async {
      payments.onIntent = (_) => paymentFailure(const PaymentConflictFailure());
      statuses([summaryOf(RentalPaymentStatus.captured)]);
      final cubit = build();

      await cubit.prepare();

      expect(cubit.state.block, PayBlockReason.alreadyPaid);
    });

    test('D-26 any other 409 shows the unavailable try-again block', () async {
      payments.onIntent = (_) => paymentFailure(const PaymentConflictFailure());
      for (final result in <Object>[
        summaryOf(RentalPaymentStatus.refunded),
        summaryOf(RentalPaymentStatus.pending),
        const PaymentNotFoundFailure(),
        const PaymentUncertainFailure(),
      ]) {
        statuses([result]);
        final cubit = build();

        await cubit.prepare();

        expect(
          cubit.state.block,
          PayBlockReason.unavailable,
          reason: '$result',
        );
      }
    });

    test(
      'D-26 a failing rental re-read falls back to the payment read',
      () async {
        payments.onIntent = (_) =>
            paymentFailure(const PaymentConflictFailure());
        var reads = 0;
        rentals.onRental = (_) {
          if (++reads == 1) return Future.value(rentalPayUnpaid);
          return rentalFailure(const RentalNetworkFailure());
        };
        statuses([summaryOf(RentalPaymentStatus.authorized)]);
        final cubit = build();

        await cubit.prepare();

        expect(cubit.state.block, PayBlockReason.alreadyPaid);
      },
    );

    test(
      'a not-confirmed answer on a cancelled rental shows Rental Cancelled',
      () async {
        payments.onIntent = (_) =>
            paymentFailure(const PaymentNotConfirmedFailure());
        var reads = 0;
        rentals.onRental = (_) async =>
            ++reads == 1 ? rentalPayUnpaid : rentalPayCancelledReleased;
        final cubit = build();

        await cubit.prepare();

        expect(cubit.state.block, PayBlockReason.rentalCancelled);
      },
    );

    test('a not-confirmed answer otherwise stays not confirmed', () async {
      payments.onIntent = (_) =>
          paymentFailure(const PaymentNotConfirmedFailure());
      final cubit = build();

      await cubit.prepare();

      expect(cubit.state.block, PayBlockReason.notConfirmed);
    });

    test('D-16 the window preflight uses the UTC day', () async {
      rentals.onRental = (_) async => rentalPayLater;
      now = DateTime.utc(2027, 3, 14, 23, 30);
      final cubit = build();

      await cubit.prepare();
      expect(cubit.state.block, PayBlockReason.windowNotOpen);

      now = DateTime.utc(2027, 3, 15, 0, 30);
      intentIs(intentOf());
      await cubit.prepare();
      expect(cubit.state.step, PayStep.ready);
    });

    test(
      'RNT-02 a Requested rental is not confirmed and makes no intent',
      () async {
        rentals.onRental = (_) async => rentalRequested;
        final cubit = build();

        await cubit.prepare();

        expect(cubit.state.block, PayBlockReason.notConfirmed);
        expect(payments.intentCalls, 0);
      },
    );

    test('a closed window is read from the rental before any intent', () async {
      rentals.onRental = (_) async => rentalPayLater;
      final cubit = build();

      await cubit.prepare();

      expect(cubit.state.block, PayBlockReason.windowNotOpen);
      expect(cubit.state.opensOn, DateTime(2027, 3, 15));
      expect(payments.intentCalls, 0);
    });

    test('a cancelled rental and a missing rental are blocked', () async {
      rentals.onRental = (_) async => rentalPayCancelledReleased;
      final cubit = build();
      await cubit.prepare();
      expect(cubit.state.block, PayBlockReason.rentalCancelled);

      rentals.onRental = (_) => rentalFailure(const RentalNotFoundFailure());
      await cubit.prepare();
      expect(cubit.state.block, PayBlockReason.notFound);
      expect(payments.intentCalls, 0);
    });

    test('a failing rental read still tries the intent', () async {
      rentals.onRental = (_) => rentalFailure(const RentalNetworkFailure());
      intentIs(intentOf());
      final cubit = build();

      await cubit.prepare();

      expect(cubit.state.step, PayStep.ready);
      expect(cubit.state.payBy, isNull);
    });

    test(
      'a second prepare while one is running makes no second intent',
      () async {
        final gate = Completer<PaymentIntent>();
        payments.onIntent = (_) => gate.future;
        final cubit = build();

        final first = cubit.prepare();
        await pumpEventQueue();
        await cubit.prepare();
        await cubit.tryAgain();
        gate.complete(intentOf());
        await first;

        expect(payments.intentCalls, 1);
      },
    );
  });

  group('pay and poll', () {
    Future<PayRentalCubit> ready() async {
      intentIs(intentOf());
      final cubit = build();
      await cubit.prepare();
      return cubit;
    }

    test('PAY-02 PAY-04 the sheet gets the key and secret, then polling reaches authorized', () async {
      final cubit = await ready();
      statuses([pending(), pending(), authorized()]);

      await cubit.pay();

      expect(gateway.requests.single.publishableKey, 'pk_test_fixture');
      expect(gateway.requests.single.clientSecret, 'pi_secret_fixture');
      expect(cubit.state.step, PayStep.authorized);
      expect(payments.paymentCalls, 3);
      expect(delays, [const Duration(seconds: 1), const Duration(seconds: 2)]);
      await pumpEventQueue();
      expect(changeEvents, 1);
    });

    test('PAY-03 the poll schedule is 1 s, 2 s, then every 4 s', () {
      expect(
        [for (var i = 0; i < 6; i++) paymentPollDelay(i).inSeconds],
        [1, 2, 4, 4, 4, 4],
      );
    });

    test('a CAPTURED poll result is authorized too', () async {
      final cubit = await ready();
      statuses([summaryOf(RentalPaymentStatus.captured)]);

      await cubit.pay();

      expect(cubit.state.step, PayStep.authorized);
    });

    test('a FAILED poll result shows the failure reason', () async {
      final cubit = await ready();
      statuses([
        summaryOf(RentalPaymentStatus.failed, failureReason: 'Declined'),
      ]);

      await cubit.pay();

      expect(cubit.state.step, PayStep.failed);
      expect(cubit.state.failureReason, 'Declined');
    });

    test('the poll cap of 30 s ends in the confirming state', () async {
      final cubit = await ready();
      statuses([pending()]);

      await cubit.pay();

      expect(cubit.state.step, PayStep.confirming);
      expect(
        delays.fold<Duration>(Duration.zero, (sum, d) => sum + d),
        greaterThanOrEqualTo(paymentPollCap),
      );
      expect(delays.take(3).map((d) => d.inSeconds), [1, 2, 4]);
      expect(delays.last, paymentPollMax);
    });

    test('a status read that fails is status-unreachable', () async {
      final cubit = await ready();
      statuses([pending(), const PaymentUncertainFailure()]);

      await cubit.pay();

      expect(cubit.state.step, PayStep.statusUnreachable);
    });

    test(
      'Refresh status resumes the poll from confirming and unreachable',
      () async {
        final cubit = await ready();
        statuses([pending()]);
        await cubit.pay();
        expect(cubit.state.step, PayStep.confirming);

        statuses([authorized()]);
        await cubit.refreshStatus();
        expect(cubit.state.step, PayStep.authorized);

        final other = await ready();
        statuses([const PaymentUncertainFailure()]);
        await other.pay();
        expect(other.state.step, PayStep.statusUnreachable);
        statuses([authorized()]);
        await other.refreshStatus();
        expect(other.state.step, PayStep.authorized);
      },
    );

    test('Refresh status does nothing outside the uncertain states', () async {
      final cubit = await ready();
      statuses([authorized()]);

      await cubit.refreshStatus();

      expect(cubit.state.step, PayStep.ready);
      expect(payments.paymentCalls, 0);
    });

    test('a dismissed sheet returns to ready with no status read', () async {
      final cubit = await ready();
      gateway.outcome = const PaymentSheetDismissed();

      await cubit.pay();

      expect(cubit.state.step, PayStep.ready);
      expect(cubit.state.sheetDismissed, isTrue);
      expect(cubit.state.sheetOpen, isFalse);
      expect(payments.paymentCalls, 0);
    });

    test('a declined sheet returns to ready with its message', () async {
      final cubit = await ready();
      gateway.outcome = const PaymentSheetFailed(message: 'Card declined.');

      await cubit.pay();

      expect(cubit.state.step, PayStep.ready);
      expect(cubit.state.sheetFailed, isTrue);
      expect(cubit.state.sheetMessage, 'Card declined.');
      expect(payments.paymentCalls, 0);
    });

    test('a gateway that throws reads the status once, then reopens', () async {
      final cubit = await ready();
      statuses([pending()]);
      gateway.gate = Completer<PaymentSheetOutcome>();
      final run = cubit.pay();
      gateway.gate!.completeError(StateError('boom'));
      await run;

      expect(payments.paymentCalls, 1);
      expect(cubit.state.step, PayStep.ready);
      expect(cubit.state.sheetFailed, isTrue);
    });

    test(
      'a thrown sheet whose payment is secured goes to authorized',
      () async {
        final cubit = await ready();
        statuses([authorized()]);
        gateway.outcome = const PaymentSheetFailed(uncertain: true);

        await cubit.pay();

        expect(cubit.state.step, PayStep.authorized);
      },
    );

    test(
      'a thrown sheet with an unreadable status is status-unreachable',
      () async {
        final cubit = await ready();
        statuses([const PaymentUncertainFailure()]);
        gateway.outcome = const PaymentSheetFailed(uncertain: true);

        await cubit.pay();

        expect(cubit.state.step, PayStep.statusUnreachable);
      },
    );

    test('a Stripe decline makes no status read', () async {
      final cubit = await ready();
      gateway.outcome = const PaymentSheetFailed(message: 'Declined');

      await cubit.pay();

      expect(payments.paymentCalls, 0);
    });

    test(
      'a FAILED read that turns secured on the next read is authorized',
      () async {
        final cubit = await ready();
        statuses([summaryOf(RentalPaymentStatus.failed), authorized()]);

        await cubit.pay();

        expect(cubit.state.step, PayStep.authorized);
      },
    );

    test('FAILED is final only after two reads 10 s apart', () async {
      final cubit = await ready();
      statuses([summaryOf(RentalPaymentStatus.failed, failureReason: 'No')]);

      await cubit.pay();

      expect(cubit.state.step, PayStep.failed);
      final elapsed = delays.fold<Duration>(Duration.zero, (a, b) => a + b);
      expect(elapsed, greaterThanOrEqualTo(paymentFailureConfirm));
      expect(payments.paymentCalls, greaterThan(2));
    });

    test(
      'a FAILED read that goes back to pending resets the confirmation',
      () async {
        final cubit = await ready();
        statuses([
          summaryOf(RentalPaymentStatus.failed),
          pending(),
          summaryOf(RentalPaymentStatus.failed),
          authorized(),
        ]);

        await cubit.pay();

        expect(cubit.state.step, PayStep.authorized);
      },
    );

    test('PAY-02 no second sheet opens while one is in progress', () async {
      final cubit = await ready();
      gateway.gate = Completer<PaymentSheetOutcome>();
      statuses([authorized()]);

      final first = cubit.pay();
      await pumpEventQueue();
      expect(cubit.state.sheetOpen, isTrue);
      await cubit.pay();
      await cubit.prepare();
      await cubit.tryAgain();
      gateway.gate!.complete(const PaymentSheetCompleted());
      await first;

      expect(gateway.requests, hasLength(1));
      expect(payments.intentCalls, 1);
      expect(cubit.state.step, PayStep.authorized);
    });

    test('pay does nothing before the screen is ready', () async {
      final cubit = build();

      await cubit.pay();

      expect(gateway.requests, isEmpty);
    });
  });

  group('try again', () {
    test(
      'Pay again re-reads the payment status before a new attempt',
      () async {
        intentIs(intentOf(status: RentalPaymentStatus.cancelled));
        final cubit = build();
        await cubit.prepare();
        expect(cubit.state.step, PayStep.attemptCancelled);

        statuses([summaryOf(RentalPaymentStatus.cancelled)]);
        intentIs(intentOf());
        await cubit.tryAgain();

        expect(payments.paymentCalls, 1);
        expect(payments.intentCalls, 2);
        expect(cubit.state.step, PayStep.ready);
      },
    );

    test(
      'Try again after a failure goes to authorized when the read says so',
      () async {
        intentIs(intentOf());
        final cubit = build();
        await cubit.prepare();
        statuses([summaryOf(RentalPaymentStatus.failed, failureReason: 'No')]);
        await cubit.pay();
        expect(cubit.state.step, PayStep.failed);

        statuses([authorized()]);
        await cubit.tryAgain();

        expect(cubit.state.step, PayStep.authorized);
        expect(payments.intentCalls, 1);
      },
    );

    test('a failing re-read does not start a new attempt', () async {
      intentIs(intentOf(status: RentalPaymentStatus.cancelled));
      final cubit = build();
      await cubit.prepare();

      statuses([const PaymentUncertainFailure()]);
      await cubit.tryAgain();

      expect(cubit.state.step, PayStep.statusUnreachable);
      expect(payments.intentCalls, 1);
    });

    test('Try again after a network block makes a fresh intent without a status read', () async {
      payments.onIntent = (_) =>
          paymentFailure(const PaymentUnavailableFailure());
      final cubit = build();
      await cubit.prepare();
      expect(cubit.state.block, PayBlockReason.unavailable);

      intentIs(intentOf());
      await cubit.tryAgain();

      expect(cubit.state.step, PayStep.ready);
      expect(payments.paymentCalls, 0);
    });
  });
}
