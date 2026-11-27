import 'dart:async';

import 'package:car_rental_mobile/src/diagnostics/fallback_error_widget.dart';
import 'package:car_rental_mobile/src/diagnostics/local_diagnostics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

class BootstrapDiagnostics {
  BootstrapDiagnostics(this.diagnostics);

  final LocalDiagnostics diagnostics;
  FlutterExceptionHandler? _previousFlutter;
  bool Function(Object, StackTrace)? _previousPlatform;
  FlutterExceptionHandler? _flutterHandler;
  bool Function(Object, StackTrace)? _platformHandler;
  ErrorWidgetBuilder? _previousBuilder;
  ErrorWidgetBuilder? _builder;

  void install({bool releaseMode = kReleaseMode}) {
    if (_flutterHandler != null) return;
    _previousFlutter = FlutterError.onError;
    _previousPlatform = PlatformDispatcher.instance.onError;
    _flutterHandler = (details) {
      diagnostics.record(
        DiagnosticEvent.frameworkFailure,
        error: details.exception,
        stack: details.stack,
      );
      (_previousFlutter ?? FlutterError.presentError)(details);
    };
    _platformHandler = (error, stack) {
      diagnostics.record(
        DiagnosticEvent.unhandledFailure,
        error: error,
        stack: stack,
      );
      return _previousPlatform?.call(error, stack) ?? false;
    };
    FlutterError.onError = _flutterHandler;
    PlatformDispatcher.instance.onError = _platformHandler;
    if (releaseMode) {
      _previousBuilder = ErrorWidget.builder;
      _builder = buildFallbackErrorWidget;
      ErrorWidget.builder = _builder!;
    }
  }

  void run(void Function() start, {bool useWebZone = kIsWeb}) {
    if (!useWebZone) {
      start();
      return;
    }
    final parent = Zone.current;
    runZonedGuarded(start, (error, stack) {
      diagnostics.record(
        DiagnosticEvent.unhandledFailure,
        error: error,
        stack: stack,
      );
      parent.handleUncaughtError(error, stack);
    });
  }

  void recordBootstrapFailure(Object error, StackTrace stack) {
    diagnostics.record(
      DiagnosticEvent.bootstrapFailure,
      error: error,
      stack: stack,
    );
  }

  void dispose() {
    if (identical(FlutterError.onError, _flutterHandler)) {
      FlutterError.onError = _previousFlutter;
    }
    if (identical(PlatformDispatcher.instance.onError, _platformHandler)) {
      PlatformDispatcher.instance.onError = _previousPlatform;
    }
    final builder = _builder;
    if (builder != null && identical(ErrorWidget.builder, builder)) {
      ErrorWidget.builder = _previousBuilder ?? ErrorWidget.builder;
    }
    _flutterHandler = null;
    _platformHandler = null;
    _builder = null;
    _previousBuilder = null;
  }
}
