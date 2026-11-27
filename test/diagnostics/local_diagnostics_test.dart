import 'dart:convert';

import 'package:car_rental_mobile/src/diagnostics/local_diagnostics.dart';
import 'package:flutter_test/flutter_test.dart';

class _CustomError implements Exception {
  _CustomError(this.message);

  final String message;

  @override
  String toString() => 'CustomError: $message';
}

void main() {
  final stamp = DateTime.utc(2026, 11, 27, 10);

  test('keeps only the newest entries within its capacity', () {
    final diagnostics = LocalDiagnostics(capacity: 3, clock: () => stamp);
    for (var i = 0; i < 10; i++) {
      diagnostics.record(
        DiagnosticEvent.unhandledFailure,
        error: StateError('$i'),
      );
    }
    expect(diagnostics.entries, hasLength(3));
  });

  test('never stores the error message or free text', () {
    final diagnostics = LocalDiagnostics(clock: () => stamp);
    diagnostics.record(
      DiagnosticEvent.unhandledFailure,
      error: _CustomError('https://api.example.com/rentals/42 Bearer abc.def'),
      stack: StackTrace.fromString(
        '#0 foo (package:car_rental_mobile/src/app/x.dart:12:3)\n'
        '#1 bar (C:\\Users\\someone\\proj\\lib\\y.dart:5:1)\n'
        '#2 baz (package:other/z.dart:9:9)\n',
      ),
    );
    final text = jsonEncode(
      diagnostics.entries.map((e) => e.toJson()).toList(),
    );
    expect(text, isNot(contains('rentals/42')));
    expect(text, isNot(contains('Bearer')));
    expect(text, isNot(contains('someone')));
    expect(text, isNot(contains('package:other')));
    expect(text, contains('package:car_rental_mobile/src/app/x.dart'));
    expect(diagnostics.entries.single.errorType, 'Exception');
  });

  test('maps error classes to a closed set of names', () {
    expect(
      LocalDiagnostics.errorTypeOf(const FormatException('x')),
      'FormatException',
    );
    expect(LocalDiagnostics.errorTypeOf(ArgumentError('x')), 'ArgumentError');
    expect(LocalDiagnostics.errorTypeOf(Object()), 'Unknown');
  });

  test('keeps at most six frames from the app package', () {
    final lines = [
      for (var i = 0; i < 20; i++)
        '#$i f (package:car_rental_mobile/src/a$i.dart:${i + 1}:1)',
    ].join('\n');
    expect(
      LocalDiagnostics.framesOf(StackTrace.fromString(lines)),
      hasLength(6),
    );
  });

  test('entries are read-only and clear empties them', () {
    final diagnostics = LocalDiagnostics(clock: () => stamp)
      ..record(DiagnosticEvent.applicationStarted);
    expect(() => diagnostics.entries.clear(), throwsUnsupportedError);
    diagnostics.clear();
    expect(diagnostics.entries, isEmpty);
  });

  test('a failing clock does not escape record', () {
    final diagnostics = LocalDiagnostics(
      clock: () => throw StateError('clock'),
    );
    expect(
      () => diagnostics.record(DiagnosticEvent.applicationStarted),
      returnsNormally,
    );
    expect(diagnostics.entries, isEmpty);
  });
}
