import 'dart:convert';
import 'dart:typed_data';

import 'package:car_rental_mobile/src/network/session_tokens.dart';
import 'package:dio/dio.dart';

typedef FakeHandler = Future<ResponseBody> Function(RequestOptions options);

class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);

  final FakeHandler handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonBody(
  int status,
  Object? body, {
  Map<String, List<String>> headers = const {},
  String contentType = 'application/json',
}) {
  return ResponseBody.fromString(
    body == null ? '' : jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [contentType],
      ...headers,
    },
  );
}

ResponseBody problemBody(
  int status,
  String code, {
  Map<String, Object?> extra = const {},
  Map<String, List<String>> headers = const {},
}) {
  return jsonBody(
    status,
    {'status': status, 'code': code, ...extra},
    headers: headers,
    contentType: 'application/problem+json',
  );
}

Map<String, Object?> authResponse({
  String access = 'access-1',
  String refresh = 'refresh-1',
  int expiresIn = 900,
  String username = 'jane',
}) {
  return {
    'accessToken': access,
    'refreshToken': refresh,
    'tokenType': 'Bearer',
    'expiresIn': expiresIn,
    'username': username,
  };
}

final testNow = DateTime.utc(2026, 11, 21, 12);

SessionTokens tokensOf(
  String access,
  String refresh, {
  Duration validFor = const Duration(minutes: 15),
}) {
  return SessionTokens(
    accessToken: access,
    refreshToken: refresh,
    expiresAt: testNow.add(validFor),
  );
}

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this.tokens, List<String>? log]) : log = log ?? [];

  SessionTokens? tokens;
  final List<String> log;
  int _epoch = 0;

  @override
  int get epoch => _epoch;

  @override
  Future<SessionTokens?> read() async => tokens;

  @override
  Future<void> write(SessionTokens value) async {
    _epoch++;
    await Future<void>.delayed(Duration.zero);
    log.add('write:${value.accessToken}:${value.refreshToken}');
    tokens = value;
  }

  @override
  Future<bool> rotate(SessionTokens value, {required int expectedEpoch}) async {
    if (_epoch != expectedEpoch) return false;
    await Future<void>.delayed(Duration.zero);
    log.add('write:${value.accessToken}:${value.refreshToken}');
    tokens = value;
    return true;
  }

  @override
  Future<void> clear() async {
    _epoch++;
    log.add('clear');
    tokens = null;
  }
}
