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

  static Uri parseApiBaseUri(String raw, {bool releaseMode = kReleaseMode}) {
    final uri = Uri.tryParse(raw.trim());
    final schemes = releaseMode ? const ['https'] : const ['http', 'https'];
    final valid =
        uri != null &&
        uri.hasAuthority &&
        uri.host.isNotEmpty &&
        schemes.contains(uri.scheme);
    if (!valid) {
      throw FormatException(
        releaseMode
            ? 'CAR_RENTAL_API_BASE_URL must be an https URL in a release '
                  'build; use --dart-define-from-file=config/prod.json'
            : 'CAR_RENTAL_API_BASE_URL must be an http(s) URL; '
                  'run with --dart-define-from-file=config/dev.json',
        raw,
      );
    }
    return uri;
  }
}
