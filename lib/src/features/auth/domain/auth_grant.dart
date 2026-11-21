import 'package:car_rental_mobile/src/network/session_tokens.dart';

final class AuthGrant {
  const AuthGrant({required this.tokens, required this.username});

  final SessionTokens tokens;
  final String username;
}
