import 'dart:async';

import 'package:car_rental_mobile/src/diagnostics/bootstrap_diagnostics.dart';
import 'package:car_rental_mobile/src/diagnostics/fallback_error_widget.dart';
import 'package:car_rental_mobile/src/diagnostics/local_diagnostics.dart';
import 'package:car_rental_mobile/src/diagnostics/startup_error_app.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late LocalDiagnostics diagnostics;
  late BootstrapDiagnostics bridge;
  late FlutterExceptionHandler? savedFlutter;
  late bool Function(Object, StackTrace)? savedPlatform;
  late ErrorWidgetBuilder savedBuilder;

  setUp(() {
    savedFlutter = FlutterError.onError;
    savedPlatform = PlatformDispatcher.instance.onError;
    savedBuilder = ErrorWidget.builder;
    diagnostics = LocalDiagnostics();
    bridge = BootstrapDiagnostics(diagnostics);
  });

  tearDown(() {
    bridge.dispose();
    FlutterError.onError = savedFlutter;
    PlatformDispatcher.instance.onError = savedPlatform;
    ErrorWidget.builder = savedBuilder;
  });

  test('records framework errors and still calls the previous handler', () {
    var forwarded = 0;
    FlutterError.onError = (_) => forwarded++;
    bridge.install(releaseMode: false);
    FlutterError.onError!(
      FlutterErrorDetails(exception: StateError('secret https://x/y/42')),
    );
    expect(forwarded, 1);
    final entry = diagnostics.entries.single;
    expect(entry.event, DiagnosticEvent.frameworkFailure);
    expect(entry.errorType, 'StateError');
    expect(entry.toJson().toString(), isNot(contains('secret')));
  });

  test(
    'records unhandled platform errors and defers to the previous handler',
    () {
      PlatformDispatcher.instance.onError = (_, _) => true;
      bridge.install(releaseMode: false);
      final handled = PlatformDispatcher.instance.onError!(
        ArgumentError('x'),
        StackTrace.empty,
      );
      expect(handled, isTrue);
      expect(
        diagnostics.entries.single.event,
        DiagnosticEvent.unhandledFailure,
      );
    },
  );

  test('install is idempotent and dispose restores the handlers', () {
    final before = FlutterError.onError;
    bridge
      ..install(releaseMode: false)
      ..install(releaseMode: false);
    expect(FlutterError.onError, isNot(same(before)));
    bridge.dispose();
    expect(FlutterError.onError, same(before));
  });

  test('records bootstrap failures', () {
    bridge.recordBootstrapFailure(
      const FormatException('bad'),
      StackTrace.empty,
    );
    expect(diagnostics.entries.single.event, DiagnosticEvent.bootstrapFailure);
  });

  test('the web zone records uncaught errors and forwards them', () async {
    final forwarded = Completer<Object>();
    await runZonedGuarded(() async {
      bridge.run(
        () => Timer.run(() => throw StateError('late')),
        useWebZone: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }, (error, _) => forwarded.complete(error));
    expect(await forwarded.future, isA<StateError>());
    expect(diagnostics.entries.single.event, DiagnosticEvent.unhandledFailure);
  });

  test('a release install swaps the red error screen for the fallback', () {
    bridge.install(releaseMode: true);
    expect(ErrorWidget.builder, same(buildFallbackErrorWidget));
    bridge.dispose();
    expect(ErrorWidget.builder, same(savedBuilder));
  });

  test('a non-release install keeps the default error widget', () {
    bridge.install(releaseMode: false);
    expect(ErrorWidget.builder, same(savedBuilder));
  });

  testWidgets('the fallback is calm and carries no error text', (tester) async {
    await tester.pumpWidget(
      buildFallbackErrorWidget(
        FlutterErrorDetails(exception: StateError('internal detail')),
      ),
    );
    expect(find.text(fallbackErrorTitle), findsOneWidget);
    expect(find.text(fallbackErrorBody), findsOneWidget);
    expect(find.textContaining('internal detail'), findsNothing);
  });

  testWidgets('the startup error screen is readable', (tester) async {
    await tester.pumpWidget(const StartupErrorApp(detail: 'Set the API URL.'));
    expect(find.text(startupErrorTitle), findsOneWidget);
    expect(find.text(startupErrorBody), findsOneWidget);
    expect(find.text('Set the API URL.'), findsOneWidget);
  });

  testWidgets('the startup error screen can hide the detail', (tester) async {
    await tester.pumpWidget(const StartupErrorApp());
    expect(find.text(startupErrorTitle), findsOneWidget);
    expect(find.byType(Text), findsNWidgets(2));
  });
}
