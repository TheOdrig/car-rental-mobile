import 'package:flutter/foundation.dart';

enum DiagnosticEvent {
  applicationStarted,
  frameworkFailure,
  unhandledFailure,
  bootstrapFailure,
}

@immutable
class DiagnosticFrame {
  const DiagnosticFrame({required this.file, required this.line});

  final String file;
  final int line;

  Map<String, Object> toJson() => {'file': file, 'line': line};
}

@immutable
class DiagnosticEntry {
  DiagnosticEntry({
    required this.timestamp,
    required this.event,
    this.errorType,
    List<DiagnosticFrame> frames = const [],
  }) : frames = List.unmodifiable(frames);

  final DateTime timestamp;
  final DiagnosticEvent event;
  final String? errorType;
  final List<DiagnosticFrame> frames;

  Map<String, Object?> toJson() => {
    'timestamp': timestamp.toUtc().toIso8601String(),
    'event': event.name,
    'error_type': errorType,
    'frames': [for (final frame in frames) frame.toJson()],
  };
}

class LocalDiagnostics {
  LocalDiagnostics({this.capacity = 50, DateTime Function()? clock})
    : assert(capacity > 0),
      _clock = clock ?? DateTime.now;

  static const _maxFrames = 6;
  static final _framePattern = RegExp(
    r'\((package:car_rental_mobile/[A-Za-z0-9_./-]+\.dart):(\d+):\d+\)',
  );

  final int capacity;
  final DateTime Function() _clock;
  final List<DiagnosticEntry> _entries = [];

  List<DiagnosticEntry> get entries => List.unmodifiable(_entries);

  void record(DiagnosticEvent event, {Object? error, StackTrace? stack}) {
    try {
      final entry = DiagnosticEntry(
        timestamp: _clock(),
        event: event,
        errorType: error == null ? null : errorTypeOf(error),
        frames: stack == null ? const [] : framesOf(stack),
      );
      _entries.add(entry);
      if (_entries.length > capacity) {
        _entries.removeRange(0, _entries.length - capacity);
      }
    } catch (_) {
      return;
    }
  }

  void clear() => _entries.clear();

  @visibleForTesting
  static String errorTypeOf(Object error) {
    return switch (error) {
      FormatException() => 'FormatException',
      RangeError() => 'RangeError',
      ArgumentError() => 'ArgumentError',
      StateError() => 'StateError',
      UnsupportedError() => 'UnsupportedError',
      AssertionError() => 'AssertionError',
      TypeError() => 'TypeError',
      Exception() => 'Exception',
      Error() => 'Error',
      _ => 'Unknown',
    };
  }

  @visibleForTesting
  static List<DiagnosticFrame> framesOf(StackTrace stack) {
    final frames = <DiagnosticFrame>[];
    for (final line in stack.toString().split('\n').take(120)) {
      final match = _framePattern.firstMatch(line);
      if (match == null) continue;
      final lineNumber = int.tryParse(match.group(2)!);
      if (lineNumber == null || lineNumber < 1) continue;
      frames.add(DiagnosticFrame(file: match.group(1)!, line: lineNumber));
      if (frames.length == _maxFrames) break;
    }
    return frames;
  }
}
