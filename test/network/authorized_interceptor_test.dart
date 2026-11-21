import 'dart:async';

import 'package:car_rental_mobile/src/network/dio_factory.dart';
import 'package:car_rental_mobile/src/network/session_tokens.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_http.dart';

class _Refresher implements TokenRefresher {
  _Refresher(this.onRefresh);

  final Future<SessionTokens> Function(String refreshToken) onRefresh;
  final List<String> used = [];

  @override
  Future<SessionTokens> refresh(String refreshToken) {
    used.add(refreshToken);
    return onRefresh(refreshToken);
  }
}

class _Harness {
  _Harness({
    required this.store,
    required this.refresher,
    required FakeHandler handler,
  }) {
    adapter = FakeAdapter((options) {
      store.log.add('request:${options.headers['Authorization']}');
      return handler(options);
    });
    dio = createAuthorizedDio(
      baseUri: Uri.parse('http://api.test'),
      store: store,
      refresher: refresher,
      signedOut: signedOut,
      now: () => testNow,
    )..httpClientAdapter = adapter;
    signedOut.stream.listen((_) => signedOutCount++);
  }

  final MemoryTokenStore store;
  final _Refresher refresher;
  final SignedOutSignal signedOut = SignedOutSignal();
  late final FakeAdapter adapter;
  late final Dio dio;
  int signedOutCount = 0;
}

Future<ResponseBody> _okWhenBearer(RequestOptions options, String bearer) {
  return Future.value(
    options.headers['Authorization'] == 'Bearer $bearer'
        ? jsonBody(200, {'ok': true})
        : problemBody(401, 'AUTHENTICATION_FAILED'),
  );
}

void main() {
  group('AuthorizedInterceptor', () {
    test('AUT-03 attaches the bearer token to a protected request', () async {
      final h = _Harness(
        store: MemoryTokenStore(tokensOf('a1', 'r1')),
        refresher: _Refresher((_) async => throw StateError('unused')),
        handler: (o) => _okWhenBearer(o, 'a1'),
      );

      final response = await h.dio.get<dynamic>('/api/v1/users/me/profile');

      expect(response.statusCode, 200);
      expect(h.refresher.used, isEmpty);
    });

    test('AUT-03 never attaches a bearer to auth endpoints', () async {
      final h = _Harness(
        store: MemoryTokenStore(tokensOf('a1', 'r1', validFor: Duration.zero)),
        refresher: _Refresher((_) async => throw StateError('unused')),
        handler: (_) async => problemBody(401, 'AUTHENTICATION_FAILED'),
      );

      await expectLater(
        h.dio.post<dynamic>('/api/v1/auth/logout', data: {'refreshToken': 'r'}),
        throwsA(isA<DioException>()),
      );

      expect(h.adapter.requests, hasLength(1));
      expect(h.adapter.requests.single.headers['Authorization'], isNull);
      expect(h.refresher.used, isEmpty);
      expect(h.signedOutCount, 0);
    });

    test('AUT-03 refreshes ahead of an expired access token', () async {
      final h = _Harness(
        store: MemoryTokenStore(tokensOf('a1', 'r1', validFor: Duration.zero)),
        refresher: _Refresher((_) async => tokensOf('a2', 'r2')),
        handler: (o) => _okWhenBearer(o, 'a2'),
      );

      final response = await h.dio.get<dynamic>('/api/v1/users/me/profile');

      expect(response.statusCode, 200);
      expect(h.refresher.used, ['r1']);
      expect(h.adapter.requests, hasLength(1));
    });

    test(
      'AUT-03 concurrent expired requests share one refresh request',
      () async {
        final gate = Completer<SessionTokens>();
        final h = _Harness(
          store: MemoryTokenStore(
            tokensOf('a1', 'r1', validFor: Duration.zero),
          ),
          refresher: _Refresher((_) => gate.future),
          handler: (o) => _okWhenBearer(o, 'a2'),
        );

        final calls = [
          for (var i = 0; i < 4; i++)
            h.dio.get<dynamic>('/api/v1/users/me/profile'),
        ];
        await Future<void>.delayed(const Duration(milliseconds: 20));
        gate.complete(tokensOf('a2', 'r2'));
        final responses = await Future.wait(calls);

        expect(responses.map((r) => r.statusCode), everyElement(200));
        expect(h.refresher.used, ['r1']);
      },
    );

    test('AUT-03 concurrent 401s trigger exactly one refresh and one retry '
        'each', () async {
      final gate = Completer<SessionTokens>();
      final h = _Harness(
        store: MemoryTokenStore(tokensOf('a1', 'r1')),
        refresher: _Refresher((_) => gate.future),
        handler: (o) => _okWhenBearer(o, 'a2'),
      );

      final calls = [
        for (var i = 0; i < 3; i++)
          h.dio.get<dynamic>('/api/v1/users/me/profile'),
      ];
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(
        h.adapter.requests,
        hasLength(3),
        reason: 'all three first attempts failed with 401',
      );
      gate.complete(tokensOf('a2', 'r2'));
      final responses = await Future.wait(calls);

      expect(responses.map((r) => r.statusCode), everyElement(200));
      expect(h.refresher.used, ['r1']);
      expect(h.adapter.requests, hasLength(6));
      expect(h.store.log.where((e) => e.startsWith('write:')), hasLength(1));
    });

    test(
      'AUT-03 persists the rotated refresh token before the retry',
      () async {
        final h = _Harness(
          store: MemoryTokenStore(tokensOf('a1', 'r1')),
          refresher: _Refresher((_) async => tokensOf('a2', 'r2')),
          handler: (o) => _okWhenBearer(o, 'a2'),
        );

        await h.dio.get<dynamic>('/api/v1/users/me/profile');

        expect(h.store.log, [
          'request:Bearer a1',
          'write:a2:r2',
          'request:Bearer a2',
        ]);
        expect(h.store.tokens?.refreshToken, 'r2');
      },
    );

    test(
      'AUT-03 a rejected refresh clears tokens and signs out once',
      () async {
        final h = _Harness(
          store: MemoryTokenStore(tokensOf('a1', 'r1')),
          refresher: _Refresher(
            (_) async => throw const RefreshRejectedException(),
          ),
          handler: (_) async => problemBody(401, 'AUTHENTICATION_FAILED'),
        );

        final calls = [
          for (var i = 0; i < 3; i++)
            h.dio
                .get<dynamic>('/api/v1/users/me/profile')
                .then<Object?>((_) => null, onError: (Object e) => e),
        ];
        final results = await Future.wait(calls);
        await Future<void>.delayed(Duration.zero);

        expect(results, everyElement(isA<DioException>()));
        expect(h.store.tokens, isNull);
        expect(h.store.log.where((e) => e == 'clear'), hasLength(1));
        expect(h.signedOutCount, 1);
        expect(h.refresher.used, ['r1']);
        expect(h.adapter.requests, hasLength(3));
      },
    );

    test(
      'AUT-03 a rejected refresh before the request signs out too',
      () async {
        final h = _Harness(
          store: MemoryTokenStore(
            tokensOf('a1', 'r1', validFor: Duration.zero),
          ),
          refresher: _Refresher(
            (_) async => throw const RefreshRejectedException(),
          ),
          handler: (_) async => jsonBody(200, {}),
        );

        await expectLater(
          h.dio.get<dynamic>('/api/v1/users/me/profile'),
          throwsA(isA<DioException>()),
        );
        await Future<void>.delayed(Duration.zero);

        expect(h.adapter.requests, isEmpty);
        expect(h.store.tokens, isNull);
        expect(h.signedOutCount, 1);
      },
    );

    test('AUT-03 a network failure during refresh keeps the tokens', () async {
      final h = _Harness(
        store: MemoryTokenStore(tokensOf('a1', 'r1')),
        refresher: _Refresher((_) async => throw const FormatException('net')),
        handler: (_) async => problemBody(401, 'AUTHENTICATION_FAILED'),
      );

      await expectLater(
        h.dio.get<dynamic>('/api/v1/users/me/profile'),
        throwsA(isA<DioException>()),
      );
      await Future<void>.delayed(Duration.zero);

      expect(h.store.tokens?.refreshToken, 'r1');
      expect(h.signedOutCount, 0);
    });

    test('AUT-03 retries the original request only once', () async {
      final h = _Harness(
        store: MemoryTokenStore(tokensOf('a1', 'r1')),
        refresher: _Refresher((_) async => tokensOf('a2', 'r2')),
        handler: (_) async => problemBody(401, 'AUTHENTICATION_FAILED'),
      );

      await expectLater(
        h.dio.get<dynamic>('/api/v1/users/me/profile'),
        throwsA(isA<DioException>()),
      );

      expect(h.refresher.used, ['r1']);
      expect(h.adapter.requests, hasLength(2));
    });

    test(
      'AUT-03 a request that lost the race reuses the newer token',
      () async {
        late final _Harness h;
        var first = true;
        h = _Harness(
          store: MemoryTokenStore(tokensOf('a1', 'r1')),
          refresher: _Refresher((_) async => throw StateError('unused')),
          handler: (o) async {
            if (first) {
              first = false;
              h.store.tokens = tokensOf('a2', 'r2');
              return problemBody(401, 'AUTHENTICATION_FAILED');
            }
            return _okWhenBearer(o, 'a2');
          },
        );

        final response = await h.dio.get<dynamic>('/api/v1/users/me/profile');

        expect(response.statusCode, 200);
        expect(h.refresher.used, isEmpty);
      },
    );

    test('a 401 without any stored tokens passes through untouched', () async {
      final h = _Harness(
        store: MemoryTokenStore(),
        refresher: _Refresher((_) async => throw StateError('unused')),
        handler: (_) async => problemBody(401, 'AUTHENTICATION_FAILED'),
      );

      await expectLater(
        h.dio.get<dynamic>('/api/v1/users/me/profile'),
        throwsA(isA<DioException>()),
      );

      expect(h.refresher.used, isEmpty);
      expect(h.signedOutCount, 0);
    });
  });
}
