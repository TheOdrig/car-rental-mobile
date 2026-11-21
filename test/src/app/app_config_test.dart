import 'package:car_rental_mobile/src/app/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppConfig.parseApiBaseUri', () {
    test('accepts http and https URLs with an authority', () {
      expect(AppConfig.parseApiBaseUri('http://10.0.2.2:8082').port, 8082);
      expect(
        AppConfig.parseApiBaseUri('https://api.example.com').scheme,
        'https',
      );
    });

    test('rejects empty and non-http values', () {
      expect(() => AppConfig.parseApiBaseUri(''), throwsFormatException);
      expect(
        () => AppConfig.parseApiBaseUri('ftp://host'),
        throwsFormatException,
      );
    });
  });

  group('AppConfig pay flag (D-20)', () {
    test('is on by default now that S5 exists', () {
      expect(
        AppConfig(apiBaseUri: Uri.parse('http://x.test')).payEnabled,
        true,
      );
    });

    test('the flag mechanism can still turn the entry off', () {
      expect(
        AppConfig(
          apiBaseUri: Uri.parse('http://x.test'),
          payEnabled: false,
        ).payEnabled,
        false,
      );
    });
  });
}
