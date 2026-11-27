import 'package:car_rental_mobile/src/app/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('release builds', () {
    test('accept an https API base URL', () {
      final uri = AppConfig.parseApiBaseUri(
        'https://api.example.com',
        releaseMode: true,
      );
      expect(uri.scheme, 'https');
    });

    test('refuse http, including local hosts', () {
      for (final raw in [
        'http://api.example.com',
        'http://10.0.2.2:8082',
        'http://localhost:8082',
      ]) {
        expect(
          () => AppConfig.parseApiBaseUri(raw, releaseMode: true),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              contains('https'),
            ),
          ),
          reason: raw,
        );
      }
    });

    test('still refuse empty and malformed values', () {
      for (final raw in ['', 'ftp://host', 'https://', 'not a url']) {
        expect(
          () => AppConfig.parseApiBaseUri(raw, releaseMode: true),
          throwsFormatException,
          reason: raw,
        );
      }
    });
  });

  group('debug and profile builds', () {
    test('keep accepting local http hosts', () {
      for (final raw in ['http://10.0.2.2:8082', 'http://localhost:8082']) {
        expect(
          AppConfig.parseApiBaseUri(raw, releaseMode: false).scheme,
          'http',
        );
      }
    });
  });

  test('the test runner is not a release build', () {
    expect(AppConfig.parseApiBaseUri('http://10.0.2.2:8082').port, 8082);
  });
}
