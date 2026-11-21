import 'dart:async';

import 'package:car_rental_mobile/src/dev_gallery/payment_fixture_data.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_format.dart';
import 'package:car_rental_mobile/src/features/payments/application/pay_rental_cubit.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_failure.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_sheet_gateway.dart';
import 'package:car_rental_mobile/src/features/payments/presentation/pay_rental_page.dart';
import 'package:car_rental_mobile/src/features/payments/presentation/pay_rental_screen.dart';
import 'package:car_rental_mobile/src/features/payments/presentation/payments_copy.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rentals_changes.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rentals_copy.dart';
import 'package:car_rental_mobile/src/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_payment_repository.dart';
import '../../../support/fake_payment_sheet_gateway.dart';
import '../../../support/fake_rental_repository.dart';

void _backgroundAndResume(WidgetTester tester) {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

void main() {
  late FakePaymentRepository payments;
  late FakeRentalRepository rentals;
  late FakePaymentSheetGateway gateway;
  late RentalsChanges changes;
  late DateTime now;
  var viewRental = 0;
  var myRentals = 0;
  var back = 0;

  setUp(() {
    payments = FakePaymentRepository();
    payments.onIntent = (_) async => intentOf();
    payments.onPayment = (_) async => summaryOf(RentalPaymentStatus.pending);
    rentals = FakeRentalRepository();
    rentals.onRental = (_) async => rentalPayUnpaid;
    gateway = FakePaymentSheetGateway();
    changes = RentalsChanges();
    now = DateTime(2027, 3, 10, 12);
    viewRental = 0;
    myRentals = 0;
    back = 0;
  });

  tearDown(() => changes.dispose());

  Future<PayRentalCubit> pump(WidgetTester tester, {bool settle = true}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cubit = PayRentalCubit(
      payments: payments,
      rentals: rentals,
      gateway: gateway,
      changes: changes,
      rentalId: 1041,
      clock: () => now,
      delay: (duration) async => now = now.add(duration),
    );
    addTearDown(cubit.close);
    unawaited(cubit.prepare());
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: BlocProvider.value(
          value: cubit,
          child: PayRentalPage(
            onBack: () => back++,
            onViewRental: () => viewRental++,
            onMyRentals: () => myRentals++,
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump();
    }
    return cubit;
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    final finder = find.text(text);
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  final payLabel = PaymentsCopy.pay(formatMoney(356, 'USD'));

  group('pay page (F-07)', () {
    testWidgets('PAY-01 default shows the amount, pay by and the demo notice', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text(PaymentsCopy.screenTitle), findsOneWidget);
      expect(find.text(PaymentsCopy.heading('CR-001041')), findsOneWidget);
      expect(find.text(PaymentsCopy.amountToAuthorize), findsOneWidget);
      expect(find.text(payLabel), findsOneWidget);
      expect(find.textContaining('Pay by'), findsOneWidget);
      expect(find.byType(DemoNotice), findsOneWidget);
      expect(gateway.requests, isEmpty);
    });

    testWidgets('preparing shows the busy line until the intent returns', (
      tester,
    ) async {
      final gate = Completer<PaymentIntent>();
      payments.onIntent = (_) => gate.future;
      final cubit = await pump(tester, settle: false);

      expect(find.text(PaymentsCopy.preparing), findsOneWidget);

      gate.complete(intentOf());
      await tester.pumpAndSettle();
      expect(find.text(payLabel), findsOneWidget);
      expect(cubit.state.step, PayStep.ready);
    });

    testWidgets('PAY-02 Pay opens the sheet, processing then authorized', (
      tester,
    ) async {
      final status = Completer<PaymentSummary>();
      await pump(tester);
      payments.onPayment = (_) => status.future;

      await tester.tap(find.text(payLabel));
      await tester.pump();
      await tester.pump();

      expect(find.text(PaymentsCopy.authorizing), findsOneWidget);
      expect(gateway.requests.single.publishableKey, 'pk_test_fixture');

      status.complete(summaryOf(RentalPaymentStatus.authorized));
      await tester.pumpAndSettle();
      expect(find.text(PaymentsCopy.authorizedTitle), findsOneWidget);
      expect(find.text(PaymentsCopy.authorizedMessage), findsOneWidget);
      expect(find.text(PaymentsCopy.offSessionNotice), findsOneWidget);
      expect(find.textContaining('charged'), findsOneWidget);

      await tapText(tester, PaymentsCopy.viewRental);
      expect(viewRental, 1);
    });

    testWidgets('D-23 PAY-05 the dev stub answer is authorized with no sheet', (
      tester,
    ) async {
      payments.onIntent = (_) async =>
          intentOf(status: RentalPaymentStatus.authorized, key: null);
      await pump(tester);

      expect(find.text(PaymentsCopy.authorizedTitle), findsOneWidget);
      expect(gateway.requests, isEmpty);
    });

    testWidgets('the Pay button is disabled while the sheet is open', (
      tester,
    ) async {
      await pump(tester);
      gateway.gate = Completer<PaymentSheetOutcome>();

      await tester.tap(find.text(payLabel));
      await tester.pump();

      expect(find.text(PaymentsCopy.processingButton), findsOneWidget);
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, PaymentsCopy.processingButton),
      );
      expect(button.onPressed, isNull);
      gateway.gate!.complete(const PaymentSheetDismissed());
      await tester.pumpAndSettle();
      expect(gateway.requests, hasLength(1));
    });

    testWidgets('a dismissed sheet shows the neutral line and can reopen', (
      tester,
    ) async {
      await pump(tester);
      gateway.outcome = const PaymentSheetDismissed();

      await tester.tap(find.text(payLabel));
      await tester.pumpAndSettle();

      expect(find.text(PaymentsProposedCopy.sheetDismissed), findsOneWidget);
      await tapText(tester, payLabel);
      expect(gateway.requests, hasLength(2));
    });

    testWidgets('a declined sheet shows its message inline', (tester) async {
      await pump(tester);
      gateway.outcome = const PaymentSheetFailed(message: 'Card declined.');

      await tester.tap(find.text(payLabel));
      await tester.pumpAndSettle();

      expect(find.text('Card declined.'), findsOneWidget);
      expect(find.text(payLabel), findsOneWidget);
    });

    testWidgets('a declined sheet without a message uses the fallback', (
      tester,
    ) async {
      await pump(tester);
      gateway.outcome = const PaymentSheetFailed();

      await tester.tap(find.text(payLabel));
      await tester.pumpAndSettle();

      expect(find.text(PaymentsCopy.sheetFallback), findsOneWidget);
    });

    testWidgets(
      'PAY-03 a FAILED status shows the reason and Try again re-reads',
      (tester) async {
        await pump(tester);
        payments.onPayment = (_) async => summaryOf(
          RentalPaymentStatus.failed,
          failureReason: 'Insufficient funds.',
        );
        await tester.tap(find.text(payLabel));
        await tester.pumpAndSettle();
        expect(find.text(PaymentsCopy.failedTitle), findsOneWidget);
        expect(find.text('Insufficient funds.'), findsOneWidget);

        final reads = payments.paymentCalls;
        await tapText(tester, PaymentsCopy.tryAgain);

        expect(payments.paymentCalls, reads + 1);
        expect(payments.intentCalls, 2);
        expect(find.text(payLabel), findsOneWidget);
      },
    );

    testWidgets('a cancelled earlier attempt offers Pay again', (tester) async {
      payments.onIntent = (_) async =>
          intentOf(status: RentalPaymentStatus.cancelled);
      await pump(tester);
      expect(find.text(PaymentsCopy.attemptCancelledTitle), findsOneWidget);

      payments.onIntent = (_) async => intentOf();
      payments.onPayment = (_) async =>
          summaryOf(RentalPaymentStatus.cancelled);
      await tapText(tester, PaymentsCopy.payAgain);

      expect(find.text(payLabel), findsOneWidget);
    });

    testWidgets(
      'the poll cap shows confirming and Refresh status resolves it',
      (tester) async {
        await pump(tester);
        await tester.tap(find.text(payLabel));
        await tester.pumpAndSettle();

        expect(find.text(PaymentsCopy.confirmingTitle), findsOneWidget);
        expect(find.text(PaymentsCopy.confirmingMessage), findsOneWidget);
        expect(find.text(payLabel), findsNothing);

        payments.onPayment = (_) async =>
            summaryOf(RentalPaymentStatus.authorized);
        await tapText(tester, PaymentsCopy.refreshStatus);

        expect(find.text(PaymentsCopy.authorizedTitle), findsOneWidget);
      },
    );

    testWidgets('resuming the app refreshes the confirming state', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(find.text(payLabel));
      await tester.pumpAndSettle();
      expect(find.text(PaymentsCopy.confirmingTitle), findsOneWidget);

      payments.onPayment = (_) async =>
          summaryOf(RentalPaymentStatus.authorized);
      _backgroundAndResume(tester);
      await tester.pumpAndSettle();

      expect(find.text(PaymentsCopy.authorizedTitle), findsOneWidget);
    });

    testWidgets('a status read that fails shows status-unreachable', (
      tester,
    ) async {
      await pump(tester);
      payments.onPayment = (_) =>
          paymentFailure(const PaymentUncertainFailure());

      await tester.tap(find.text(payLabel));
      await tester.pumpAndSettle();

      expect(find.text(PaymentsCopy.unavailableTitle), findsOneWidget);
      expect(find.text(PaymentsProposedCopy.statusUnreachable), findsOneWidget);
      expect(find.text(payLabel), findsNothing);

      payments.onPayment = (_) async =>
          summaryOf(RentalPaymentStatus.authorized);
      await tapText(tester, PaymentsCopy.refreshStatus);
      expect(find.text(PaymentsCopy.authorizedTitle), findsOneWidget);
    });

    testWidgets('View rental and My rentals call back', (tester) async {
      payments.onIntent = (_) => paymentFailure(const PaymentNotFoundFailure());
      await pump(tester);
      await tapText(tester, PaymentsCopy.myRentals);
      expect(myRentals, 1);
    });
  });

  group('blocked states (PAY-06)', () {
    final cases = <String, (Future<PaymentIntent> Function(), List<String>)>{
      'window not open': (
        () => paymentFailure(
          PaymentWindowNotOpenFailure(opensOn: DateTime(2027, 3, 15)),
        ),
        [
          PaymentsCopy.windowNotOpenTitle,
          PaymentsCopy.windowOpensOn(formatDate(DateTime(2027, 3, 15))),
        ],
      ),
      'deadline passed': (
        () => paymentFailure(const PaymentDeadlinePassedFailure()),
        [PaymentsCopy.deadlineTitle, PaymentsCopy.deadlineMessage],
      ),
      'not confirmed': (
        () => paymentFailure(const PaymentNotConfirmedFailure()),
        [PaymentsCopy.notConfirmedTitle, PaymentsCopy.notConfirmedMessage],
      ),
      'already paid': (
        () {
          payments.onPayment = (_) async =>
              summaryOf(RentalPaymentStatus.captured);
          return paymentFailure<PaymentIntent>(const PaymentConflictFailure());
        },
        [PaymentsCopy.settledTitle, PaymentsCopy.settledMessage],
      ),
      'a 409 that is not secured': (
        () => paymentFailure(const PaymentConflictFailure()),
        [PaymentsCopy.unavailableTitle, PaymentsCopy.unavailableMessage],
      ),
      'not found': (
        () => paymentFailure(const PaymentNotFoundFailure()),
        [PaymentsCopy.notFoundTitle, PaymentsCopy.notFoundMessage],
      ),
      'unavailable': (
        () => paymentFailure(const PaymentUnavailableFailure()),
        [PaymentsCopy.unavailableTitle, PaymentsCopy.unavailableMessage],
      ),
      'rate limited': (
        () => paymentFailure(
          const PaymentRateLimitedFailure(retryAfterSeconds: 30),
        ),
        [PaymentsCopy.unavailableTitle, RentalsCopy.rateLimited(30)],
      ),
      'config missing': (
        () async => intentOf(key: ''),
        [PaymentsCopy.configMissingTitle, PaymentsCopy.configMissingMessage],
      ),
    };
    cases.forEach((name, spec) {
      testWidgets(name, (tester) async {
        payments.onIntent = (_) => spec.$1();
        await pump(tester);

        for (final text in spec.$2) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
        expect(find.text(payLabel), findsNothing);
        expect(gateway.requests, isEmpty);
      });
    });

    testWidgets('D-24 a 409 on a cancelled rental shows Rental Cancelled', (
      tester,
    ) async {
      payments.onIntent = (_) => paymentFailure(const PaymentConflictFailure());
      var reads = 0;
      rentals.onRental = (_) async =>
          ++reads == 1 ? rentalPayUnpaid : rentalPayCancelledReleased;

      await pump(tester);

      expect(find.text(PaymentsCopy.rentalCancelledTitle), findsOneWidget);
      expect(find.text(PaymentsCopy.settledTitle), findsNothing);
    });

    testWidgets('a pre-confirmation rental shows not confirmed', (
      tester,
    ) async {
      rentals.onRental = (_) async =>
          rentalPayUnpaid.copyWithStatus(RentalStatus.requested);
      await pump(tester);

      expect(find.text(PaymentsCopy.notConfirmedTitle), findsOneWidget);
      expect(payments.intentCalls, 0);
    });
  });
}

extension on Rental {
  Rental copyWithStatus(RentalStatus status) => Rental(
    id: id,
    car: car,
    startDate: startDate,
    endDate: endDate,
    days: days,
    dailyPrice: dailyPrice,
    totalPrice: totalPrice,
    currency: currency,
    status: status,
    createTime: createTime,
  );
}
