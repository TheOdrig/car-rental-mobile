import 'package:car_rental_mobile/src/dev_gallery/cases/account/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/car-detail/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/car-filters/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/car-list/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/change-password/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/damage-detail/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/damage-dispute/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/damage-list/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/pay-rental/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/profile-edit/fixtures.dart';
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

Future<void> _scrollTo(WidgetTester tester, String text, int steps) async {
  final scrollable = find.byType(Scrollable).first;
  for (
    var i = 0;
    i < steps && find.textContaining(text).evaluate().isEmpty;
    i++
  ) {
    await tester.drag(scrollable, const Offset(0, -300));
    await tester.pump();
  }
}

void main() {
  testWidgets('index shows the served SHA', (tester) async {
    await _pump(tester, const Size(1200, 900));
    expect(find.byKey(const Key('served-sha')), findsOneWidget);
    expect(previewSha, 'unknown');
    expect(tester.takeException(), isNull);
  });

  testWidgets('index lists the feature areas and their screens', (
    tester,
  ) async {
    await _pump(tester, const Size(1200, 900));
    for (final area in galleryAreas) {
      final titles = [
        area,
        for (final screen in galleryScreens)
          if (screen.area == area) screen.title,
      ];
      for (final text in titles) {
        await _scrollTo(tester, text, 400);
        expect(find.textContaining(text), findsWidgets, reason: text);
      }
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('index lists the notes and the alternative microcopy', (
    tester,
  ) async {
    await _pump(tester, const Size(1200, 900));
    for (final text in ['Notes', 'Back to damage report', 'Search cars']) {
      await _scrollTo(tester, text, 250);
      expect(find.textContaining(text), findsWidgets, reason: text);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('every payment state is selectable through the URL', (
    tester,
  ) async {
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

  testWidgets('every profile and damage state is selectable through the URL', (
    tester,
  ) async {
    final router = await _pump(tester, const Size(1200, 900));
    for (final screen in [
      accountScreen,
      profileEditScreen,
      changePasswordScreen,
      damageListScreen,
      damageDetailScreen,
      damageDisputeScreen,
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

  test('every screen belongs to a known feature area', () {
    for (final screen in galleryScreens) {
      expect(galleryAreas, contains(screen.area), reason: screen.id);
    }
  });

  testWidgets('every rental state is selectable through the URL', (
    tester,
  ) async {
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

  testWidgets('every catalog state is selectable through the URL', (
    tester,
  ) async {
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
