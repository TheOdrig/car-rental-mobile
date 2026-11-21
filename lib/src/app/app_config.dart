import 'package:flutter/foundation.dart';

@immutable
class AppConfig {
  const AppConfig({required this.apiBaseUri, this.payEnabled = true});

  factory AppConfig.fromEnvironment() {
    const raw = String.fromEnvironment('CAR_RENTAL_API_BASE_URL');
    const pay = bool.fromEnvironment(
      'CAR_RENTAL_PAY_ENABLED',
      defaultValue: true,
    );
    return AppConfig(apiBaseUri: parseApiBaseUri(raw), payEnabled: pay);
  }

  final Uri apiBaseUri;
  final bool payEnabled;

  static Uri parseApiBaseUri(String raw) {
    final uri = Uri.tryParse(raw.trim());
    final valid =
        uri != null &&
        uri.hasAuthority &&
        (uri.scheme == 'http' || uri.scheme == 'https');
    if (!valid) {
      throw FormatException(
        'CAR_RENTAL_API_BASE_URL must be an http(s) URL; '
        'run with --dart-define-from-file=config/dev.json',
        raw,
      );
    }
    return uri;
  }
}
