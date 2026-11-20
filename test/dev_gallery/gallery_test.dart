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
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('blocked on O-02'), findsOneWidget);
    expect(previewSha, 'unknown');
    expect(tester.takeException(), isNull);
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
