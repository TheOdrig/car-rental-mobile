import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:car_rental_mobile/src/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> pumpPhoneState(
  WidgetTester tester,
  GalleryState state, {
  double textScale = 1,
  bool dark = false,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      darkTheme: buildAppDarkTheme(),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Builder(builder: state.builder),
    ),
  );
  await tester.pump();
}

Future<void> pumpPhoneWidget(
  WidgetTester tester,
  Widget child, {
  double textScale = 1,
  bool dark = false,
  double height = 844,
}) async {
  tester.view.physicalSize = Size(390, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      darkTheme: buildAppDarkTheme(),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: c!,
      ),
      home: child,
    ),
  );
  await tester.pump();
}

void defineStateRenderTests(
  GalleryScreen screen,
  Map<String, List<String>> expectedTexts,
) {
  group('${screen.id} renders every state at 390x844', () {
    for (final state in screen.states) {
      for (final scale in const [1.0, 1.5]) {
        for (final dark in const [false, true]) {
          testWidgets('${state.id} scale $scale ${dark ? 'dark' : 'light'}', (
            tester,
          ) async {
            await pumpPhoneState(tester, state, textScale: scale, dark: dark);
            expect(tester.takeException(), isNull);
            for (final text in expectedTexts[state.id] ?? const <String>[]) {
              expect(find.text(text), findsWidgets, reason: text);
            }
          });
        }
      }
    }
  });

  test('${screen.id} has an expectation for every state', () {
    expect(expectedTexts.keys.toSet(), screen.states.map((s) => s.id).toSet());
  });
}
