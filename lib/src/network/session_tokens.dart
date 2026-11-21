import 'dart:async';

final class SessionTokens {
  const SessionTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;

  bool isExpired(DateTime now, {Duration skew = const Duration(seconds: 30)}) {
    return !now.add(skew).isBefore(expiresAt);
  }
}

abstract interface class TokenStore {
  int get epoch;

  Future<SessionTokens?> read();

  Future<void> write(SessionTokens tokens);

  Future<bool> rotate(SessionTokens tokens, {required int expectedEpoch});

  Future<void> clear();
}

abstract interface class TokenRefresher {
  Future<SessionTokens> refresh(String refreshToken);
}

final class RefreshRejectedException implements Exception {
  const RefreshRejectedException();

  @override
  String toString() => 'RefreshRejectedException';
}

final class SessionSupersededException implements Exception {
  const SessionSupersededException();

  @override
  String toString() => 'SessionSupersededException';
}

final class SignedOutSignal {
  final StreamController<void> _controller = StreamController<void>.broadcast();

  Stream<void> get stream => _controller.stream;

  void emit() {
    if (!_controller.isClosed) _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}
