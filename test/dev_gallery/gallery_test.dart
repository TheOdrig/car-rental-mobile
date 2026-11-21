import 'package:car_rental_mobile/src/dev_gallery/cases/car-detail/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/car-filters/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/car-list/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/pay-rental/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/rental-cancel-confirmed/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/rental-detail-payment/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/rental-detail/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/rental-list/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/rental-request/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/gallery_app.dart';
import 'package:car_rental_mobile/src/dev_gallery/gallery_catalog.dart';
import 'package:car_rental_mobile/src/dev_gallery/gallery_shell.dart';
import 'package:car_rental_mobile/src/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

Future<GoRouter> _pump(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = buildGalleryRouter(ValueNotifier(ThemeMode.light));
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
  );
  await tester.pumpAndSettle();
  return router;
}

void main() {
  testWidgets('index lists the blocked screen, O-02 and the served SHA', (
    tester,
  ) async {
    await _pump(tester, const Size(1200, 900));
    await tester.scrollUntilVisible(
      find.textContaining('blocked on O-02'),
      800,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('blocked on O-02'), findsOneWidget);
    expect(previewSha, 'unknown');
    expect(tester.takeException(), isNull);
  });

  testWidgets('index lists the S3 screens, D-10, D-11 and O-03 to O-05', (
    tester,
  ) async {
    await _pump(tester, const Size(1200, 900));
    final scrollable = find.byType(Scrollable).first;
    for (final text in [
      'D-10',
      'D-11',
      'Car list',
      'Car filters',
      'Car detail',
      'O-03: ',
      'O-04: ',
      'O-05: ',
    ]) {
      for (
        var i = 0;
        i < 120 && find.textContaining(text).evaluate().isEmpty;
        i++
      ) {
        await tester.drag(scrollable, const Offset(0, -300));
        await tester.pump();
      }
      expect(find.textContaining(text), findsWidgets, reason: text);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('index lists the S4 screens, D-16 and O-06 to O-10', (
    tester,
  ) async {
    await _pump(tester, const Size(1200, 900));
    final scrollable = find.byType(Scrollable).first;
    for (final text in [
      'D-16',
      'Rental request',
      'My rentals',
      'Rental detail',
      'O-06: ',
      'O-07: ',
      'O-08: ',
      'O-09: ',
      'O-10: ',
    ]) {
      for (
        var i = 0;
        i < 160 && find.textContaining(text).evaluate().isEmpty;
        i++
      ) {
        await tester.drag(scrollable, const Offset(0, -300));
        await tester.pump();
      }
      expect(find.textContaining(text), findsWidgets, reason: text);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('index lists the S5 screens, D-04, D-18 and O-11 to O-13', (
    tester,
  ) async {
    await _pump(tester, const Size(1200, 900));
    final scrollable = find.byType(Scrollable).first;
    for (final text in [
      'D-04',
      'D-18',
      'Pay rental',
      'Rental detail, payment status',
      'Cancel a confirmed rental',
      'O-11: ',
      'O-12: ',
      'O-13: ',
      'FlutterFragmentActivity',
    ]) {
      for (
        var i = 0;
        i < 120 && find.textContaining(text).evaluate().isEmpty;
        i++
      ) {
        await tester.drag(scrollable, const Offset(0, -300));
        await tester.pump();
      }
      expect(find.textContaining(text), findsWidgets, reason: text);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('every S5 state is selectable through the URL', (tester) async {
    final router = await _pump(tester, const Size(1200, 900));
    for (final screen in [
      payRentalScreen,
      rentalDetailPaymentScreen,
      rentalCancelConfirmedScreen,
    ]) {
      for (final state in screen.states) {
        router.go(screen.stateRoute(state.id));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          tester.takeException(),
          isNull,
          reason: '${screen.id}/${state.id}',
        );
      }
    }
  });

  testWidgets('every S4 state is selectable through the URL', (tester) async {
    final router = await _pump(tester, const Size(1200, 900));
    for (final screen in [
      rentalRequestScreen,
      rentalListScreen,
      rentalDetailScreen,
    ]) {
      for (final state in screen.states) {
        router.go(screen.stateRoute(state.id));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          tester.takeException(),
          isNull,
          reason: '${screen.id}/${state.id}',
        );
      }
    }
  });

  testWidgets('every S3 state is selectable through the URL', (tester) async {
    final router = await _pump(tester, const Size(1200, 900));
    for (final screen in [carListScreen, carFiltersScreen, carDetailScreen]) {
      for (final state in screen.states) {
        router.go(screen.stateRoute(state.id));
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: '${screen.id}/${state.id}',
        );
      }
    }
    router.go('/car-detail?state=range-unavailable');
    await tester.pumpAndSettle();
    expect(find.textContaining('are UNAVAILABLE'), findsOneWidget);
  });

  testWidgets('a state is selectable through the URL on a wide viewport', (
    tester,
  ) async {
    final router = await _pump(tester, const Size(1200, 900));
    router.go('/login?state=rate-limited');
    await tester.pumpAndSettle();
    expect(
      find.text('Too many attempts. Please try again in 45 seconds.'),
      findsOneWidget,
    );
    final frame = tester.getSize(
      find.descendant(
        of: find.byType(PhoneFrame),
        matching: find.byType(Scaffold),
      ),
    );
    expect(frame, const Size(390, 844));
    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow viewports render the screen full width', (tester) async {
    final router = await _pump(tester, const Size(360, 780));
    router.go('/register?state=conflict');
    await tester.pumpAndSettle();
    expect(find.byType(PhoneFrame), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an unknown state falls back to the first state', (tester) async {
    final router = await _pump(tester, const Size(1200, 900));
    router.go('/forgot-password?state=missing');
    await tester.pumpAndSettle();
    expect(find.text('Send Reset Link'), findsOneWidget);
  });
}
