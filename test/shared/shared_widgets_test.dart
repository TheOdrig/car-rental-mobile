import 'dart:async';

import 'package:car_rental_mobile/src/shared/presentation/app_network_image.dart';
import 'package:car_rental_mobile/src/shared/presentation/app_text_field.dart';
import 'package:car_rental_mobile/src/shared/presentation/confirm_dialog.dart';
import 'package:car_rental_mobile/src/shared/presentation/content_width.dart';
import 'package:car_rental_mobile/src/shared/presentation/notice_banner.dart';
import 'package:car_rental_mobile/src/shared/presentation/periodic_refresh.dart';
import 'package:car_rental_mobile/src/shared/presentation/refresh_area.dart';
import 'package:car_rental_mobile/src/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => MaterialApp(
  theme: buildAppTheme(),
  home: Scaffold(body: child),
);

void main() {
  group('AppTextField live validation', () {
    testWidgets('keeps the submit error until the user edits, then follows '
        'the text', (tester) async {
      final controller = TextEditingController(text: 'x');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          AppTextField(
            label: 'Name',
            controller: controller,
            errorText: 'Name is required',
            live: true,
            liveError: (text) =>
                text.trim().isEmpty ? 'Name is required' : null,
          ),
        ),
      );
      expect(find.text('Name is required'), findsOneWidget);

      controller.text = 'Jane';
      await tester.pumpAndSettle();
      expect(find.text('Name is required'), findsNothing);

      controller.text = '';
      await tester.pumpAndSettle();
      expect(find.text('Name is required'), findsOneWidget);
    });

    testWidgets('does not validate before the first submit', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          AppTextField(
            label: 'Name',
            controller: controller,
            liveError: (text) => 'always wrong',
          ),
        ),
      );
      controller.text = 'a';
      await tester.pumpAndSettle();
      expect(find.text('always wrong'), findsNothing);
    });

    testWidgets('the error height animates instead of jumping', (tester) async {
      final controller = TextEditingController(text: 'a');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          AppTextField(
            label: 'Name',
            controller: controller,
            live: true,
            errorText: 'bad',
            liveError: (text) => text.isEmpty ? 'bad' : null,
          ),
        ),
      );
      expect(find.byType(AnimatedSize), findsOneWidget);
    });

    testWidgets('reduced motion removes the size animation', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: Scaffold(
            body: AppTextField(label: 'Name', controller: controller),
          ),
        ),
      );
      expect(find.byType(AnimatedSize), findsNothing);
    });
  });

  group('showConfirmDialog', () {
    Future<bool?> open(WidgetTester tester, String tap) async {
      bool? result;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showConfirmDialog(
                  context,
                  title: 'Remove?',
                  message: 'It will be gone.',
                  cancelLabel: 'Cancel',
                  confirmLabel: 'Remove',
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Remove?'), findsOneWidget);
      expect(find.text('It will be gone.'), findsOneWidget);
      await tester.tap(find.text(tap));
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('confirm resolves true', (tester) async {
      expect(await open(tester, 'Remove'), isTrue);
    });

    testWidgets('cancel resolves false', (tester) async {
      expect(await open(tester, 'Cancel'), isFalse);
    });
  });

  group('PeriodicRefresh', () {
    Future<void> pumpTicker(
      WidgetTester tester, {
      required bool active,
      required List<int> ticks,
    }) {
      return tester.pumpWidget(
        _app(
          PeriodicRefresh(
            active: active,
            onTick: () => ticks.add(ticks.length),
            child: const SizedBox(),
          ),
        ),
      );
    }

    testWidgets('ticks every 30 seconds while active', (tester) async {
      final ticks = <int>[];
      await pumpTicker(tester, active: true, ticks: ticks);
      await tester.pump(const Duration(seconds: 29));
      expect(ticks, isEmpty);
      await tester.pump(const Duration(seconds: 2));
      expect(ticks, hasLength(1));
      await tester.pump(const Duration(seconds: 30));
      expect(ticks, hasLength(2));
    });

    testWidgets('stops when it becomes inactive', (tester) async {
      final ticks = <int>[];
      await pumpTicker(tester, active: true, ticks: ticks);
      await pumpTicker(tester, active: false, ticks: ticks);
      await tester.pump(const Duration(minutes: 2));
      expect(ticks, isEmpty);
    });

    testWidgets('pauses while another route covers the screen', (tester) async {
      final ticks = <int>[];
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          home: PeriodicRefresh(
            active: true,
            onTick: () => ticks.add(1),
            child: const Scaffold(),
          ),
        ),
      );
      unawaited(
        navigator.currentState!.push(
          MaterialPageRoute<void>(builder: (_) => const Scaffold()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(minutes: 2));
      expect(ticks, isEmpty);

      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 31));
      expect(ticks, hasLength(1));
    });

    testWidgets('stops after dispose', (tester) async {
      final ticks = <int>[];
      await pumpTicker(tester, active: true, ticks: ticks);
      await tester.pumpWidget(_app(const SizedBox()));
      await tester.pump(const Duration(minutes: 2));
      expect(ticks, isEmpty);
    });
  });

  group('RefreshArea', () {
    testWidgets('pulling shows the indicator for a visible moment and '
        'refetches', (tester) async {
      var calls = 0;
      await tester.pumpWidget(
        _app(
          RefreshArea(
            onRefresh: () async => calls++,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [SizedBox(height: 100, child: Text('row'))],
            ),
          ),
        ),
      );
      await tester.fling(find.text('row'), const Offset(0, 400), 1000);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(RefreshProgressIndicator), findsOneWidget);
      expect(calls, 1);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(RefreshProgressIndicator), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byType(RefreshProgressIndicator), findsNothing);
    });
  });

  group('layout helpers', () {
    testWidgets('content is capped near 640 on a wide screen', (tester) async {
      tester.view.physicalSize = const Size(1200, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late EdgeInsets padding;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) {
              padding = centeredPadding(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(padding.left, 280);
      expect(1200 - padding.horizontal, maxContentWidth);
    });

    testWidgets('a phone keeps the 16 dp gutter', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late EdgeInsets padding;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) {
              padding = centeredPadding(context, top: 8, bottom: 24);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(padding, const EdgeInsets.fromLTRB(16, 8, 16, 24));
    });

    testWidgets('decode pixels follow the laid out size and pixel ratio', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      int? width;
      int? unusable;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) {
              width = imageDecodePixels(context, 100);
              unusable = imageDecodePixels(context, double.infinity);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(width, 300);
      expect(unusable, isNull);
    });
  });

  group('NoticeBanner', () {
    testWidgets('renders success, error with title and the bar layout', (
      tester,
    ) async {
      var dismissed = 0;
      await tester.pumpWidget(
        _app(
          Column(
            children: [
              const NoticeBanner.success(message: 'Saved'),
              const NoticeBanner.error(title: 'Failed', message: 'Try again'),
              NoticeBanner.error(
                message: 'Bar',
                layout: NoticeLayout.bar,
                onDismiss: () => dismissed++,
                dismissLabel: 'Dismiss error',
              ),
              NoticeBanner.forNote(const ResultNote.success('From note')),
            ],
          ),
        ),
      );
      expect(find.text('Saved'), findsOneWidget);
      expect(find.text('Failed'), findsOneWidget);
      expect(find.text('From note'), findsOneWidget);
      await tester.tap(find.byTooltip('Dismiss error'));
      expect(dismissed, 1);
    });
  });
}
