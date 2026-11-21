import 'package:car_rental_mobile/src/features/auth/data/auth_api.dart';
import 'package:car_rental_mobile/src/features/auth/data/default_auth_repository.dart';
import 'package:car_rental_mobile/src/features/auth/data/profile_api.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_failure.dart';
import 'package:car_rental_mobile/src/network/dio_factory.dart';
import 'package:car_rental_mobile/src/network/session_tokens.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_http.dart';

class _Flow {
  _Flow({required FakeHandler profile, required FakeHandler refresh}) {
    final authDio = Dio(BaseOptions(baseUrl: 'http://api.test'))
      ..httpClientAdapter = FakeAdapter(refresh);
    final api = AuthApi(dio: authDio, now: () => testNow);
    final authorized = createAuthorizedDio(
      baseUri: Uri.parse('http://api.test'),
      store: store,
      refresher: api,
      signedOut: signedOut,
      now: () => testNow,
    )..httpClientAdapter = FakeAdapter(profile);
    repository = DefaultAuthRepository(
      authApi: api,
      profileApi: ProfileApi(dio: authorized),
      store: store,
    );
  }

  final MemoryTokenStore store = MemoryTokenStore(tokensOf('a1', 'r1'));
  final SignedOutSignal signedOut = SignedOutSignal();
  late final DefaultAuthRepository repository;
}

ResponseBody _profile401(RequestOptions options) {
  return options.headers['Authorization'] == 'Bearer a2'
      ? jsonBody(200, {'username': 'jane'})
      : problemBody(401, 'AUTHENTICATION_FAILED');
}

void main() {
  group('restore through repository, interceptor and refresh', () {
    test(
      'AUT-03 a 401 then a successful refresh restores the profile',
      () async {
        final flow = _Flow(
          profile: (o) async => _profile401(o),
          refresh: (_) async =>
              jsonBody(200, authResponse(access: 'a2', refresh: 'r2')),
        );

        final profile = await flow.repository.restore();

        expect(profile?.username, 'jane');
        expect(flow.store.tokens?.refreshToken, 'r2');
      },
    );

    test(
      'M2 a 401 then a refresh timeout is a network failure and keeps tokens',
      () async {
        final flow = _Flow(
          profile: (o) async => _profile401(o),
          refresh: (o) async => throw DioException(
            requestOptions: o,
            type: DioExceptionType.connectionTimeout,
          ),
        );

        await expectLater(
          flow.repository.restore(),
          throwsA(isA<NetworkFailure>()),
        );
        expect(flow.store.tokens?.refreshToken, 'r1');
        expect(flow.store.log, isNot(contains('clear')));
      },
    );

    test(
      'M2 a 401 then a refresh 429 is a rate limit and keeps tokens',
      () async {
        final flow = _Flow(
          profile: (o) async => _profile401(o),
          refresh: (_) async => problemBody(
            429,
            'RATE_LIMIT_EXCEEDED',
            extra: {
              'details': {'retryAfterSeconds': 7},
            },
          ),
        );

        await expectLater(
          flow.repository.restore(),
          throwsA(
            isA<RateLimitedFailure>().having(
              (f) => f.retryAfterSeconds,
              'retryAfterSeconds',
              7,
            ),
          ),
        );
        expect(flow.store.tokens?.refreshToken, 'r1');
      },
    );

    test('M2 a 401 then a refresh 5xx keeps tokens', () async {
      final flow = _Flow(
        profile: (o) async => _profile401(o),
        refresh: (_) async => problemBody(503, 'SERVICE_UNAVAILABLE'),
      );

      await expectLater(
        flow.repository.restore(),
        throwsA(isA<UnknownFailure>()),
      );
      expect(flow.store.tokens?.refreshToken, 'r1');
    });

    test(
      'AUT-03 a 401 then a rejected refresh clears tokens and restores nothing',
      () async {
        final flow = _Flow(
          profile: (o) async => _profile401(o),
          refresh: (_) async => problemBody(401, 'INVALID_TOKEN'),
        );
        var signedOutCount = 0;
        flow.signedOut.stream.listen((_) => signedOutCount++);

        final profile = await flow.repository.restore();
        await Future<void>.delayed(Duration.zero);

        expect(profile, isNull);
        expect(flow.store.tokens, isNull);
        expect(signedOutCount, 1);
      },
    );

    test(
      'M2 an expired token with a refresh timeout is a network failure',
      () async {
        final flow = _Flow(
          profile: (o) async => _profile401(o),
          refresh: (o) async => throw DioException(
            requestOptions: o,
            type: DioExceptionType.connectionError,
          ),
        );
        flow.store.tokens = tokensOf('a1', 'r1', validFor: Duration.zero);

        await expectLater(
          flow.repository.restore(),
          throwsA(isA<NetworkFailure>()),
        );
        expect(flow.store.tokens?.refreshToken, 'r1');
      },
    );

    test(
      'M2 an expired token with a rejected refresh restores nothing',
      () async {
        final flow = _Flow(
          profile: (o) async => _profile401(o),
          refresh: (_) async => problemBody(401, 'INVALID_TOKEN'),
        );
        flow.store.tokens = tokensOf('a1', 'r1', validFor: Duration.zero);

        expect(await flow.repository.restore(), isNull);
        expect(flow.store.tokens, isNull);
      },
    );
  });

  test('SessionTokens type is exported for the flow', () {
    expect(tokensOf('a', 'r'), isA<SessionTokens>());
  });
}
