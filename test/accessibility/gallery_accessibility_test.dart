import 'package:car_rental_mobile/src/dev_gallery/gallery_catalog.dart';
import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:car_rental_mobile/src/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester,
  GalleryState state, {
  required Size size,
  required bool dark,
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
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

void main() {
  for (final screen in galleryScreens) {
    group('${screen.id} accessibility', () {
      for (final state in screen.states) {
        for (final dark in const [false, true]) {
          final mode = dark ? 'dark' : 'light';
          testWidgets('${state.id} $mode meets the tap target, label and '
              'contrast guidelines', (tester) async {
            final handle = tester.ensureSemantics();
            await _pump(tester, state, size: const Size(390, 844), dark: dark);
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
            await expectLater(tester, meetsGuideline(textContrastGuideline));
            handle.dispose();
          });
        }

        testWidgets('${state.id} has no overflow at text scale 2.0', (
          tester,
        ) async {
          await _pump(
            tester,
            state,
            size: const Size(390, 844),
            dark: false,
            textScale: 2,
          );
          expect(tester.takeException(), isNull);
        });

        testWidgets('${state.id} has no overflow in landscape', (tester) async {
          await _pump(tester, state, size: const Size(844, 390), dark: false);
          expect(tester.takeException(), isNull);
        });
      }
    });
  }
}
