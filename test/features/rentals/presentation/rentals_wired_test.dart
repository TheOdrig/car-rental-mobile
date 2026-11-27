import 'dart:async';

import 'package:car_rental_mobile/src/dev_gallery/catalog_fixture_data.dart';
import 'package:car_rental_mobile/src/dev_gallery/payment_fixture_data.dart';
import 'package:car_rental_mobile/src/dev_gallery/rental_fixture_data.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/catalog_failure.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_failure.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_detail_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_list_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_request_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rentals_changes.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_failure.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_detail_page.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_list_page.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_payment_copy.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_request_page.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rentals_copy.dart';
import 'package:car_rental_mobile/src/shared/format.dart';
import 'package:car_rental_mobile/src/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_catalog_repository.dart';
import '../../../support/fake_payment_repository.dart';
import '../../../support/fake_rental_repository.dart';

final _now = DateTime.utc(2027, 3, 10, 12);
final _start = DateTime(2027, 3, 12);
final _end = DateTime(2027, 3, 15);

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: child));
  await tester.pumpAndSettle();
}

Rental _created() => Rental(
  id: 1042,
  car: const RentalCar(id: 101, brand: 'Toyota', model: 'Corolla'),
  startDate: _start,
  endDate: _end,
  days: 4,
  dailyPrice: 49.14,
  totalPrice: 196.56,
  currency: 'USD',
  status: RentalStatus.requested,
  createTime: _now,
);

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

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
  late FakeCatalogRepository catalog;
  late FakeRentalRepository rentals;
  late FakePaymentRepository payments;
  late RentalsChanges changes;
  var home = 0;
  var openedRentals = 0;
  int? viewed;
  int? payFor;

  setUp(() {
    catalog = FakeCatalogRepository();
    rentals = FakeRentalRepository();
    payments = FakePaymentRepository();
    changes = RentalsChanges();
    home = 0;
    openedRentals = 0;
    viewed = null;
    payFor = null;
  });

  tearDown(() => changes.dispose());

  Future<RentalRequestCubit> pumpRequest(
    WidgetTester tester, {
    DateTime? start,
    DateTime? end,
    bool noDates = false,
  }) async {
    final cubit = RentalRequestCubit(
      catalog: catalog,
      rentals: rentals,
      changes: changes,
      carId: 101,
      start: noDates ? null : start ?? _start,
      end: noDates ? null : end ?? _end,
      clock: () => _now,
    );
    addTearDown(cubit.close);
    unawaited(cubit.load());
    await _pump(
      tester,
      BlocProvider.value(
        value: cubit,
        child: RentalRequestPage(
          onBack: () {},
          onBrowseCars: () => home++,
          onChooseDifferentDates: () {},
          onOpenRentals: () => openedRentals++,
          onViewRental: (id) => viewed = id,
          onReturnHome: () => home++,
        ),
      ),
    );
    return cubit;
  }

  Future<void> submit(WidgetTester tester) async {
    await _reveal(tester, find.text(RentalsCopy.requestRental));
    await tester.tap(find.text(RentalsCopy.requestRental));
    await tester.pumpAndSettle();
  }

  group('request page (F-05)', () {
    testWidgets('default shows the car, dates, estimate and the form', (
      tester,
    ) async {
      await pumpRequest(tester);

      expect(find.text(RentalsCopy.checkoutTitle), findsOneWidget);
      expect(find.text('Toyota Corolla'), findsOneWidget);
      expect(find.text(r'$196.56'), findsWidgets);
      await _reveal(tester, find.text(RentalsCopy.noPaymentNote));
      expect(find.text(RentalsCopy.requestRental), findsOneWidget);
      expect(rentals.requests, isEmpty);
    });

    testWidgets('RNT-06 the note is sent with the request', (tester) async {
      rentals.onRequest = (_) async => _created();
      await pumpRequest(tester);

      await _reveal(tester, find.text(RentalsCopy.notesTitle));
      await tester.enterText(find.byType(TextField), 'Noon pickup');
      await submit(tester);

      expect(rentals.requests.single.notes, 'Noon pickup');
      expect(find.text(RentalsCopy.successTitle), findsOneWidget);
      expect(find.text('CR-001042'), findsOneWidget);
    });

    testWidgets('submitting locks the button and shows Processing', (
      tester,
    ) async {
      final gate = Completer<Rental>();
      rentals.onRequest = (_) => gate.future;
      await pumpRequest(tester);

      await _reveal(tester, find.text(RentalsCopy.requestRental));
      await tester.tap(find.text(RentalsCopy.requestRental));
      await tester.pump();

      expect(find.text(RentalsCopy.processing), findsOneWidget);
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);

      gate.complete(_created());
      await tester.pumpAndSettle();
      expect(find.text(RentalsCopy.successTitle), findsOneWidget);
    });

    testWidgets(
      'RNT-02 success: View Booking Details opens the created rental',
      (tester) async {
        rentals.onRequest = (_) async => _created();
        await pumpRequest(tester);
        await submit(tester);

        await _reveal(tester, find.text(RentalsCopy.viewBookingDetails));
        await tester.tap(find.text(RentalsCopy.viewBookingDetails));
        await tester.pumpAndSettle();

        expect(viewed, 1042);
        expect(find.text(RentalsProposedCopy.expiresNote), findsOneWidget);
      },
    );

    final errors = <String, (RentalFailure, String)>{
      'dates taken': (
        const RentalDatesUnavailableFailure(),
        RentalsCopy.carBooked,
      ),
      'car unavailable': (
        const RentalCarUnavailableFailure(carStatus: 'maintenance'),
        'This car is in maintenance and cannot be booked right now.',
      ),
      'open limit': (
        const RentalOpenLimitFailure(limit: 3),
        RentalsCopy.openRequestLimit(3),
      ),
      'too long': (
        const RentalTooLongFailure(days: 30),
        RentalsCopy.tooLong(30),
      ),
      'too far ahead': (
        const RentalTooFarAheadFailure(days: 180),
        RentalsCopy.tooFarAhead(180),
      ),
      'start in the past': (
        const RentalStartInPastFailure(),
        RentalsCopy.startInPast,
      ),
      'end before start': (
        const RentalEndBeforeStartFailure(),
        RentalsCopy.endBeforeStart,
      ),
      'rate limited': (
        const RentalRateLimitedFailure(retryAfterSeconds: 45),
        RentalsCopy.rateLimited(45),
      ),
      'network': (
        const RentalNetworkFailure(),
        RentalsProposedCopy.genericError,
      ),
      'server error': (
        const RentalUnknownFailure(statusCode: 500),
        RentalsProposedCopy.genericError,
      ),
    };
    errors.forEach((name, spec) {
      testWidgets('error state: $name', (tester) async {
        rentals.onRequest = (_) => rentalFailure(spec.$1);
        await pumpRequest(tester);

        await submit(tester);

        await _reveal(tester, find.text(spec.$2));
        expect(find.text(spec.$2), findsOneWidget);
        expect(find.text(RentalsCopy.successTitle), findsNothing);
        final blocked =
            spec.$1 is RentalDatesUnavailableFailure ||
            spec.$1 is RentalCarUnavailableFailure;
        await _reveal(tester, find.text(RentalsCopy.requestRental));
        final button = tester.widget<FilledButton>(find.byType(FilledButton));
        expect(button.onPressed == null, blocked);
      });
    });

    testWidgets('RNT-01 uncertain: paused button, check My Rentals, no retry', (
      tester,
    ) async {
      rentals.onRequest = (_) => rentalFailure(const RentalUncertainFailure());
      await pumpRequest(tester);

      await submit(tester);

      await _reveal(tester, find.text(RentalsProposedCopy.uncertainPaused));
      expect(find.text(RentalsProposedCopy.uncertainTitle), findsOneWidget);
      expect(find.text(RentalsProposedCopy.uncertainBody), findsOneWidget);
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);

      await tester.tap(find.text(RentalsCopy.myRentals));
      expect(openedRentals, 1);
      expect(rentals.requests, hasLength(1));
    });

    testWidgets('RNT-01 uncertain then resume finds the rental and succeeds', (
      tester,
    ) async {
      rentals.onRequest = (_) => rentalFailure(const RentalUncertainFailure());
      rentals.onMine = () async => const [];
      final cubit = await pumpRequest(tester);
      await submit(tester);
      expect(cubit.state.submit, RentalSubmitStep.uncertain);

      rentals.onMine = () async => [
        Rental(
          id: 1050,
          car: const RentalCar(id: 101, brand: 'Toyota', model: 'Corolla'),
          startDate: _start,
          endDate: _end,
          days: 4,
          dailyPrice: 49.14,
          totalPrice: 196.56,
          currency: 'USD',
          status: RentalStatus.requested,
          createTime: _now,
        ),
      ];
      _backgroundAndResume(tester);
      await tester.pumpAndSettle();

      expect(find.text(RentalsCopy.successTitle), findsOneWidget);
      expect(find.text('CR-001050'), findsOneWidget);
      expect(rentals.requests, hasLength(1));
    });

    testWidgets('RNT-01 Check again reconciles and succeeds on a match', (
      tester,
    ) async {
      rentals.onRequest = (_) => rentalFailure(const RentalUncertainFailure());
      rentals.onMine = () async => const [];
      final cubit = await pumpRequest(tester);
      await submit(tester);
      expect(cubit.state.submit, RentalSubmitStep.uncertain);
      expect(rentals.mineCalls, 1);

      await _reveal(tester, find.text(RentalsProposedCopy.checkAgain));
      await tester.tap(find.text(RentalsProposedCopy.checkAgain));
      await tester.pumpAndSettle();
      expect(rentals.mineCalls, 2);
      expect(cubit.state.submit, RentalSubmitStep.uncertain);

      rentals.onMine = () async => [_created()];
      await tester.tap(find.text(RentalsProposedCopy.checkAgain));
      await tester.pumpAndSettle();

      expect(find.text(RentalsCopy.successTitle), findsOneWidget);
      expect(rentals.requests, hasLength(1));
    });

    testWidgets('route states: loading error, not found, missing, invalid', (
      tester,
    ) async {
      catalog.onCar = (_) => networkDown();
      final cubit = await pumpRequest(tester);
      expect(find.text(RentalsCopy.carLoadErrorTitle), findsOneWidget);

      catalog.onCar = (_) => notFound();
      await tester.tap(find.text(RentalsCopy.tryAgain));
      await tester.pumpAndSettle();
      expect(find.text(RentalsCopy.carNotFoundTitle), findsOneWidget);
      expect(cubit.state.phase, RentalRequestPhase.carNotFound);
    });

    testWidgets('missing dates offers Browse Cars', (tester) async {
      await pumpRequest(tester, noDates: true);

      expect(find.text(RentalsCopy.missingTitle), findsOneWidget);
      await tester.tap(find.text(RentalsCopy.browseCars));
      expect(home, 1);
      expect(catalog.carRequests, 0);
    });

    testWidgets('invalid dates show the rule text and no form', (tester) async {
      await pumpRequest(
        tester,
        start: DateTime(2027, 3, 9),
        end: DateTime(2027, 3, 12),
      );

      expect(find.text(RentalsCopy.invalidDatesTitle), findsOneWidget);
      expect(find.text(RentalsCopy.startInPast), findsOneWidget);
      expect(find.text(RentalsCopy.requestRental), findsNothing);
    });

    testWidgets('D-16 a 400 price preview blocks with the dates message', (
      tester,
    ) async {
      catalog.onPrice = (_, _, _) =>
          Future.error(const CatalogValidationFailure());
      await pumpRequest(tester);

      await _reveal(tester, find.text(RentalsCopy.carBooked));
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
    });

    testWidgets('CAT-04 an unavailable car cannot be requested', (
      tester,
    ) async {
      catalog.onCar = (_) async => fixtureCarDetailMaintenance;
      await pumpRequest(tester);

      await _reveal(
        tester,
        find.text('This car is in maintenance and cannot be booked right now.'),
      );
      expect(rentals.requests, isEmpty);
    });
  });

  group('list page (F-06)', () {
    Future<RentalListCubit> pumpList(
      WidgetTester tester, {
      bool payEnabled = false,
    }) async {
      final cubit = RentalListCubit(
        repository: rentals,
        changes: changes,
        clock: () => rentalFixtureToday,
      );
      addTearDown(cubit.close);
      unawaited(cubit.load());
      await _pump(
        tester,
        BlocProvider.value(
          value: cubit,
          child: Scaffold(
            body: RentalListPage(
              payEnabled: payEnabled,
              onBrowseCars: () => home++,
              onOpenRental: (id) => viewed = id,
              onOpenCar: (_) {},
              onPay: (_) {},
            ),
          ),
        ),
      );
      return cubit;
    }

    testWidgets('RNT-08 shows tabs with counts and the stat tiles', (
      tester,
    ) async {
      rentals.onMine = () async => fixtureRentals;
      await pumpList(tester);

      expect(find.text(RentalsCopy.rentalsTitle), findsOneWidget);
      expect(find.text(RentalsCopy.totalRentals), findsOneWidget);
      expect(find.text('${fixtureRentals.length}'), findsWidgets);
      final tab = find.bySemanticsLabel(RegExp(r'^Cancelled, '));
      await tester.ensureVisible(tab);
      await tester.pumpAndSettle();
      await tester.tap(tab);
      await tester.pumpAndSettle();
      expect(find.text('Cancelled by you'), findsOneWidget);
    });

    testWidgets('empty account offers Browse Cars', (tester) async {
      await pumpList(tester);

      expect(find.text(RentalsCopy.emptyTitle(RentalTab.all)), findsOneWidget);
      await tester.tap(find.text(RentalsCopy.browseCars));
      expect(home, 1);
    });

    testWidgets('error state retries', (tester) async {
      rentals.onMine = () => rentalFailure(const RentalNetworkFailure());
      await pumpList(tester);
      expect(find.text(RentalsCopy.listErrorTitle), findsOneWidget);

      rentals.onMine = () async => fixtureRentals;
      await tester.tap(find.text(RentalsCopy.tryAgain));
      await tester.pumpAndSettle();

      expect(find.text(RentalsCopy.listErrorTitle), findsNothing);
      expect(find.text(RentalsCopy.rentalsTitle), findsOneWidget);
    });

    testWidgets('RNT-05 pull-to-refresh reloads the list', (tester) async {
      rentals.onMine = () async => [rentalRequested];
      await pumpList(tester);
      expect(rentals.mineCalls, 1);

      rentals.onMine = () async => fixtureRentals;
      await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();

      expect(rentals.mineCalls, 2);
    });

    testWidgets('RNT-05 resuming the app reloads the list', (tester) async {
      rentals.onMine = () async => [rentalRequested];
      await pumpList(tester);

      _backgroundAndResume(tester);
      await tester.pumpAndSettle();

      expect(rentals.mineCalls, 2);
    });

    testWidgets('RNT-04 cancel confirms before the API call', (tester) async {
      rentals.onRental = (_) async => rentalRequested;
      rentals.onMine = () async => [rentalRequested];
      rentals.onCancel = (_) async => rentalRequested;
      await pumpList(tester);

      await tester.tap(find.text(RentalsCopy.cancelAction));
      await tester.pumpAndSettle();
      expect(find.text(RentalsCopy.cancelListTitle), findsOneWidget);
      expect(rentals.cancels, isEmpty);

      await tester.tap(find.text(RentalsCopy.keepRental));
      await tester.pumpAndSettle();
      expect(find.text(RentalsCopy.cancelListTitle), findsNothing);
      expect(rentals.cancels, isEmpty);

      await tester.tap(find.text(RentalsCopy.cancelAction));
      await tester.pumpAndSettle();
      await tester.tap(find.text(RentalsCopy.cancelListConfirm));
      await tester.pumpAndSettle();

      expect(rentals.cancels, [1042]);
      expect(find.text(RentalsCopy.cancelListTitle), findsNothing);
    });

    testWidgets('RNT-04 a refused cancel shows the failed state', (
      tester,
    ) async {
      rentals.onRental = (_) async => rentalRequested;
      rentals.onMine = () async => [rentalRequested];
      rentals.onCancel = (_) =>
          rentalFailure(const RentalCancelNotAllowedFailure());
      await pumpList(tester);

      await tester.tap(find.text(RentalsCopy.cancelAction));
      await tester.pumpAndSettle();
      await tester.tap(find.text(RentalsCopy.cancelListConfirm));
      await tester.pumpAndSettle();

      expect(find.text(RentalsCopy.cancelFailedTitle), findsOneWidget);
      expect(find.text(RentalsCopy.cancelNotAllowed), findsOneWidget);
    });

    testWidgets('D-20 RNT-09 the Pay entry is hidden while the flag is off', (
      tester,
    ) async {
      rentals.onMine = () async => [rentalConfirmedPayable];
      await pumpList(tester);

      expect(find.text(RentalAction.pay.label), findsNothing);
      expect(find.textContaining('Pay by'), findsNothing);
      expect(find.text(RentalAction.view.label), findsOneWidget);
    });

    testWidgets('D-20 the Pay entry shows when the flag is on', (tester) async {
      rentals.onMine = () async => [rentalConfirmedPayable];
      await pumpList(tester, payEnabled: true);

      expect(find.text(RentalAction.pay.label), findsOneWidget);
    });

    testWidgets('a card opens the rental', (tester) async {
      rentals.onMine = () async => [rentalRequested];
      await pumpList(tester);

      await tester.tap(find.text('CR-001042'));

      expect(viewed, 1042);
    });
  });

  group('detail page (RNT-03)', () {
    Future<RentalDetailCubit> pumpDetail(
      WidgetTester tester, {
      bool payEnabled = false,
    }) async {
      final cubit = RentalDetailCubit(
        repository: rentals,
        payments: payments,
        changes: changes,
        rentalId: 1042,
        clock: () => rentalFixtureToday,
      );
      addTearDown(cubit.close);
      unawaited(cubit.load());
      await _pump(
        tester,
        BlocProvider.value(
          value: cubit,
          child: RentalDetailPage(
            payEnabled: payEnabled,
            onBack: () {},
            onOpenRentals: () => openedRentals++,
            onBrowseCars: () => home++,
            onOpenCar: (_) {},
            onPay: (rental) => payFor = rental.id,
          ),
        ),
      );
      return cubit;
    }

    testWidgets('RNT-04 shows the rental and cancels after the confirmation', (
      tester,
    ) async {
      rentals.onRental = (_) async => rentalRequested;
      rentals.onCancel = (_) async => rentalRequested;
      await pumpDetail(tester);
      expect(find.text('Rental CR-001042'), findsOneWidget);

      await tester.tap(find.text(RentalsCopy.cancelAction));
      await tester.pumpAndSettle();
      expect(find.text(RentalsCopy.cancelDetailTitle), findsNWidgets(2));
      expect(rentals.cancels, isEmpty);

      await tester.tap(
        find.widgetWithText(FilledButton, RentalsCopy.cancelDetailConfirm),
      );
      await tester.pumpAndSettle();

      expect(rentals.cancels, [1042]);
      expect(rentals.rentalCalls, greaterThanOrEqualTo(2));
    });

    testWidgets('RNT-10 the detail has no Driver Details card', (tester) async {
      rentals.onRental = (_) async => rentalRequested;
      await pumpDetail(tester);

      expect(find.textContaining('Driver'), findsNothing);
    });

    testWidgets('D-18 a rental in use has no cancel button', (tester) async {
      rentals.onRental = (_) async => rentalInUse;
      await pumpDetail(tester);

      expect(find.text(RentalsCopy.cancelAction), findsNothing);
    });

    testWidgets(
      'D-20 Pay Now is hidden with the flag off and shown with it on',
      (tester) async {
        rentals.onRental = (_) async => rentalConfirmedPayable;
        payments.onPayment = (_) async =>
            summaryOf(RentalPaymentStatus.pending, rentalId: 1041);
        await pumpDetail(tester);
        expect(find.text(RentalsCopy.payNow), findsNothing);

        await pumpDetail(tester, payEnabled: true);
        expect(find.text(RentalsCopy.payNow), findsOneWidget);
      },
    );

    testWidgets('not found and failure states', (tester) async {
      rentals.onRental = (_) => rentalFailure(const RentalNotFoundFailure());
      await pumpDetail(tester);
      expect(find.text(RentalsCopy.pageNotFoundTitle), findsOneWidget);
      await tester.tap(find.text(RentalsCopy.myRentals));
      expect(openedRentals, 1);

      rentals.onRental = (_) => rentalFailure(const RentalNetworkFailure());
      await pumpDetail(tester);
      expect(find.text(RentalsCopy.detailErrorTitle), findsOneWidget);

      rentals.onRental = (_) async => rentalRequested;
      await tester.tap(find.text(RentalsCopy.tryAgain));
      await tester.pumpAndSettle();
      expect(find.text('Rental CR-001042'), findsOneWidget);
    });

    testWidgets('RNT-05 resuming the app refreshes the open detail', (
      tester,
    ) async {
      rentals.onRental = (_) async => rentalRequested;
      await pumpDetail(tester);
      expect(rentals.rentalCalls, 1);

      rentals.onRental = (_) async => rentalConfirmedPayable;
      _backgroundAndResume(tester);
      await tester.pumpAndSettle();

      expect(rentals.rentalCalls, 2);
      expect(
        find.text(RentalsCopy.statusLabel(RentalStatus.confirmed)),
        findsWidgets,
      );
    });

    testWidgets('pull-to-refresh reloads the detail', (tester) async {
      rentals.onRental = (_) async => rentalRequested;
      await pumpDetail(tester);

      await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();

      expect(rentals.rentalCalls, 2);
    });

    group('D-41 quiet refresh leaves an open cancel dialog alone', () {
      Future<void> advance(WidgetTester tester) async {
        await tester.pump(const Duration(seconds: 31));
        await tester.pumpAndSettle();
      }

      Future<void> openDialog(WidgetTester tester) async {
        await tester.tap(find.text(RentalsCopy.cancelAction));
        await tester.pumpAndSettle();
        expect(find.text(RentalsCopy.cancelDetailTitle), findsNWidgets(2));
      }

      testWidgets('confirm step survives the 30 s tick and a resume', (
        tester,
      ) async {
        rentals.onRental = (_) async => rentalRequested;
        await pumpDetail(tester);
        await openDialog(tester);
        final calls = rentals.rentalCalls;

        await advance(tester);
        _backgroundAndResume(tester);
        await tester.pumpAndSettle();

        expect(find.text(RentalsCopy.cancelDetailTitle), findsNWidgets(2));
        expect(rentals.cancels, isEmpty);
        expect(rentals.rentalCalls, calls + 1);
      });

      testWidgets('failed step survives the 30 s tick', (tester) async {
        rentals.onRental = (_) async => rentalRequested;
        rentals.onCancel = (_) => rentalFailure(const RentalNetworkFailure());
        await pumpDetail(tester);
        await openDialog(tester);
        await tester.tap(
          find.widgetWithText(FilledButton, RentalsCopy.cancelDetailConfirm),
        );
        await tester.pumpAndSettle();
        expect(find.text(RentalsCopy.cancelFailedTitle), findsOneWidget);
        final calls = rentals.rentalCalls;

        await advance(tester);
        await advance(tester);

        expect(find.text(RentalsCopy.cancelFailedTitle), findsOneWidget);
        expect(rentals.rentalCalls, calls);
      });

      testWidgets('outcome-changed step survives the 30 s tick', (
        tester,
      ) async {
        rentals.onRental = (_) async => rentalConfirmedPayable;
        payments.onPayment = (_) async =>
            summaryOf(RentalPaymentStatus.pending, rentalId: 1041);
        await pumpDetail(tester);
        await openDialog(tester);
        payments.onPayment = (_) async =>
            summaryOf(RentalPaymentStatus.authorized, rentalId: 1041);
        await tester.tap(
          find.widgetWithText(FilledButton, RentalsCopy.cancelDetailConfirm),
        );
        await tester.pumpAndSettle();
        expect(rentals.cancels, isEmpty);
        expect(find.text(RentalsCopy.cancelDetailTitle), findsNWidgets(2));
        final calls = rentals.rentalCalls;

        await advance(tester);
        await advance(tester);

        expect(find.text(RentalsCopy.cancelDetailTitle), findsNWidgets(2));
        expect(rentals.rentalCalls, calls);
      });

      testWidgets('the tick resumes after the dialog is dismissed', (
        tester,
      ) async {
        rentals.onRental = (_) async => rentalRequested;
        await pumpDetail(tester);
        await openDialog(tester);
        await tester.tap(find.text(RentalsCopy.keepRental).last);
        await tester.pumpAndSettle();
        final calls = rentals.rentalCalls;

        await advance(tester);

        expect(rentals.rentalCalls, calls + 1);
      });
    });

    group('payment card (F-06, PAY-03)', () {
      testWidgets(
        'an authorized payment shows its status and the PAY-04 note',
        (tester) async {
          rentals.onRental = (_) async => rentalPayAuthorized;
          payments.onPayment = (_) async =>
              summaryOf(RentalPaymentStatus.authorized, amount: 145.5);
          await pumpDetail(tester, payEnabled: true);

          expect(find.text(RentalsCopy.paymentTitle), findsOneWidget);
          expect(find.text(RentalPaymentsCopy.authorized), findsWidgets);
          expect(find.text(RentalPaymentsCopy.authorizedNote), findsOneWidget);
          expect(find.text(RentalsCopy.payNow), findsNothing);
          expect(payments.paymentCalls, 1);
        },
      );

      testWidgets('a pending payment offers Pay now and opens the pay route', (
        tester,
      ) async {
        rentals.onRental = (_) async => rentalConfirmedPayable;
        payments.onPayment = (_) async =>
            summaryOf(RentalPaymentStatus.pending);
        await pumpDetail(tester, payEnabled: true);

        expect(find.text(RentalPaymentsCopy.awaitingPayment), findsOneWidget);
        await _reveal(tester, find.text(RentalsCopy.payNow));
        await tester.tap(find.text(RentalsCopy.payNow));

        expect(payFor, 1041);
      });

      testWidgets('a cancelled payment offers Pay again', (tester) async {
        rentals.onRental = (_) async => rentalConfirmedPayable;
        payments.onPayment = (_) async =>
            summaryOf(RentalPaymentStatus.cancelled);
        await pumpDetail(tester, payEnabled: true);

        await _reveal(tester, find.text(RentalPaymentsCopy.payAgain));
        await tester.tap(find.text(RentalPaymentsCopy.payAgain));

        expect(payFor, 1041);
      });

      testWidgets('a failed read shows the load-failed banner', (tester) async {
        rentals.onRental = (_) async => rentalConfirmedPayable;
        payments.onPayment = (_) =>
            paymentFailure(const PaymentUncertainFailure());
        await pumpDetail(tester, payEnabled: true);

        expect(find.text(RentalPaymentsCopy.loadFailed), findsOneWidget);
        expect(find.text(RentalsCopy.payNow), findsNothing);
      });

      testWidgets('no payment yet shows the not-started line', (tester) async {
        rentals.onRental = (_) async => rentalConfirmedPayable;
        await pumpDetail(tester, payEnabled: true);

        expect(find.text(RentalPaymentsCopy.notStarted), findsOneWidget);
      });
    });

    group('Confirmed cancel (D-18, D-25, PAY-07)', () {
      Future<void> openCancel(
        WidgetTester tester,
        Rental rental,
        RentalPaymentStatus? status,
      ) async {
        rentals.onRental = (_) async => rental;
        if (status != null) {
          payments.onPayment = (_) async => summaryOf(status);
        }
        await pumpDetail(tester, payEnabled: true);
        await tester.tap(find.text(RentalsCopy.cancelAction));
        await tester.pumpAndSettle();
      }

      testWidgets('the dialog states the held amount is released', (
        tester,
      ) async {
        await openCancel(
          tester,
          rentalPayAuthorized,
          RentalPaymentStatus.authorized,
        );

        expect(
          find.text(
            RentalPaymentsProposedCopy.cancelAuthorized(
              formatMoney(
                rentalPayAuthorized.totalPrice,
                rentalPayAuthorized.currency,
              ),
            ),
          ),
          findsOneWidget,
        );
      });

      testWidgets('the dialog says nothing was taken for an unpaid rental', (
        tester,
      ) async {
        await openCancel(tester, rentalPayUnpaid, null);

        expect(
          find.text(RentalPaymentsProposedCopy.cancelUnpaid),
          findsOneWidget,
        );
      });

      testWidgets('the dialog promises a full refund for a captured payment', (
        tester,
      ) async {
        await openCancel(
          tester,
          rentalPayCapturedConfirmed,
          RentalPaymentStatus.captured,
        );

        expect(
          find.text(
            RentalPaymentsProposedCopy.cancelCaptured(
              formatMoney(
                rentalPayCapturedConfirmed.totalPrice,
                rentalPayCapturedConfirmed.currency,
              ),
            ),
          ),
          findsOneWidget,
        );
      });

      testWidgets('confirming cancels, then reloads the rental and payment', (
        tester,
      ) async {
        var cancelled = false;
        rentals.onRental = (_) async =>
            cancelled ? rentalPayCancelledReleased : rentalPayAuthorized;
        rentals.onCancel = (_) async {
          cancelled = true;
          return rentalPayCancelledReleased;
        };
        payments.onPayment = (_) async => summaryOf(
          cancelled
              ? RentalPaymentStatus.cancelled
              : RentalPaymentStatus.authorized,
        );
        await pumpDetail(tester, payEnabled: true);
        final before = payments.paymentCalls;
        await tester.tap(find.text(RentalsCopy.cancelAction));
        await tester.pumpAndSettle();

        await tester.tap(
          find.widgetWithText(FilledButton, RentalsCopy.cancelDetailConfirm),
        );
        await tester.pumpAndSettle();

        expect(rentals.cancels, [1042]);
        expect(payments.paymentCalls, greaterThan(before + 1));
        expect(find.text(RentalsCopy.cancelDetailTitle), findsNothing);
        expect(find.text(RentalPaymentsCopy.cancelled), findsWidgets);
      });

      testWidgets('a 402 shows the payment failure sentence and no cancel', (
        tester,
      ) async {
        await openCancel(
          tester,
          rentalPayAuthorized,
          RentalPaymentStatus.authorized,
        );
        rentals.onCancel = (_) =>
            rentalFailure(const RentalPaymentFailedFailure());

        await tester.tap(
          find.widgetWithText(FilledButton, RentalsCopy.cancelDetailConfirm),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(RentalPaymentsProposedCopy.cancelPaymentFailed),
          findsOneWidget,
        );
        expect(find.text(RentalsCopy.cancelFailedTitle), findsOneWidget);
        expect(find.text(RentalsCopy.cancelDetailTitle), findsNWidgets(2));
      });

      testWidgets('a payment that changed shows the new outcome first', (
        tester,
      ) async {
        await openCancel(tester, rentalPayUnpaid, RentalPaymentStatus.pending);
        payments.onPayment = (_) async =>
            summaryOf(RentalPaymentStatus.authorized);

        await tester.tap(
          find.widgetWithText(FilledButton, RentalsCopy.cancelDetailConfirm),
        );
        await tester.pumpAndSettle();

        expect(rentals.cancels, isEmpty);
        expect(
          find.text(
            RentalPaymentsProposedCopy.cancelAuthorized(
              formatMoney(rentalPayUnpaid.totalPrice, rentalPayUnpaid.currency),
            ),
          ),
          findsOneWidget,
        );
      });
    });
  });
}
