import 'package:car_rental_mobile/src/features/auth/data/auth_api.dart';
import 'package:car_rental_mobile/src/features/auth/data/profile_api.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_failure.dart';
import 'package:car_rental_mobile/src/features/auth/domain/registration_data.dart';
import 'package:car_rental_mobile/src/network/session_tokens.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_http.dart';

AuthApi _api(FakeHandler handler, [FakeAdapter? out]) {
  final adapter = out ?? FakeAdapter(handler);
  final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
    ..httpClientAdapter = adapter;
  return AuthApi(dio: dio, now: () => testNow);
}

Future<AuthFailure> _failureOf(Future<Object?> call) async {
  try {
    await call;
  } on AuthFailure catch (failure) {
    return failure;
  }
  throw StateError('expected an AuthFailure');
}

void main() {
  group('AuthApi', () {
    test(
      'AUT-01 login posts username and password and parses tokens',
      () async {
        final adapter = FakeAdapter((_) async => jsonBody(200, authResponse()));
        final api = _api((_) async => jsonBody(200, authResponse()), adapter);

        final grant = await api.login(
          username: 'jane',
          password: 'secret-pass',
        );

        final request = adapter.requests.single;
        expect(request.method, 'POST');
        expect(request.path, '/api/v1/auth/login');
        expect(request.data, {'username': 'jane', 'password': 'secret-pass'});
        expect(grant.username, 'jane');
        expect(grant.tokens.accessToken, 'access-1');
        expect(grant.tokens.refreshToken, 'refresh-1');
        expect(
          grant.tokens.expiresAt,
          testNow.add(const Duration(seconds: 900)),
        );
      },
    );

    test('AUT-05 register sends only the API fields', () async {
      final adapter = FakeAdapter((_) async => jsonBody(201, authResponse()));
      final api = _api((_) async => jsonBody(201, authResponse()), adapter);

      await api.register(
        const RegistrationData(
          username: 'jane',
          email: 'jane@example.com',
          password: 'secret-pass',
          firstName: 'Jane',
        ),
      );

      expect(adapter.requests.single.path, '/api/v1/auth/register');
      expect(adapter.requests.single.data, {
        'username': 'jane',
        'email': 'jane@example.com',
        'password': 'secret-pass',
        'firstName': 'Jane',
      });
    });

    test('AUT-05 forgot-password posts the email', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, {'message': 'sent'}),
      );
      final api = _api((_) async => jsonBody(200, {}), adapter);

      await api.forgotPassword('jane@example.com');

      expect(adapter.requests.single.path, '/api/v1/auth/forgot-password');
      expect(adapter.requests.single.data, {'email': 'jane@example.com'});
    });

    test('AUT-04 logout posts the refresh token', () async {
      final adapter = FakeAdapter((_) async => jsonBody(204, null));
      final api = _api((_) async => jsonBody(204, null), adapter);

      await api.logout('r1');

      expect(adapter.requests.single.path, '/api/v1/auth/logout');
      expect(adapter.requests.single.data, {'refreshToken': 'r1'});
      expect(adapter.requests.single.headers['Authorization'], isNull);
    });

    test('AUT-03 refresh returns the rotated tokens', () async {
      final api = _api(
        (_) async => jsonBody(200, authResponse(access: 'a2', refresh: 'r2')),
      );

      final tokens = await api.refresh('r1');

      expect(tokens.accessToken, 'a2');
      expect(tokens.refreshToken, 'r2');
    });

    test('AUT-03 refresh maps a 401 to a rejected refresh', () async {
      final api = _api((_) async => problemBody(401, 'INVALID_TOKEN'));

      await expectLater(
        api.refresh('r1'),
        throwsA(isA<RefreshRejectedException>()),
      );
    });

    test(
      'AUT-03 refresh keeps a 429 as a rate limit, not a rejection',
      () async {
        final api = _api(
          (_) async => problemBody(
            429,
            'RATE_LIMIT_EXCEEDED',
            extra: {
              'details': {'retryAfterSeconds': 3},
            },
          ),
        );

        final failure = await _failureOf(api.refresh('r1'));

        expect(failure, isA<RateLimitedFailure>());
      },
    );

    group('error mapping', () {
      test('401 becomes invalid credentials', () async {
        final api = _api(
          (_) async => problemBody(401, 'AUTHENTICATION_FAILED'),
        );

        final failure = await _failureOf(
          api.login(username: 'jane', password: 'wrong-pass'),
        );

        expect(failure, isA<InvalidCredentialsFailure>());
      });

      test('409 USER_ALREADY_EXISTS becomes a conflict', () async {
        final api = _api((_) async => problemBody(409, 'USER_ALREADY_EXISTS'));

        final failure = await _failureOf(
          api.register(
            const RegistrationData(
              username: 'jane',
              email: 'jane@example.com',
              password: 'secret-pass',
            ),
          ),
        );

        expect(failure, isA<UserAlreadyExistsFailure>());
      });

      test('another 409 stays unknown', () async {
        final api = _api((_) async => problemBody(409, 'DATA_CONFLICT'));

        final failure = await _failureOf(api.forgotPassword('a@b.co'));

        expect(failure, isA<UnknownFailure>());
        expect((failure as UnknownFailure).statusCode, 409);
        expect(failure.code, 'DATA_CONFLICT');
      });

      test('429 carries retryAfterSeconds from the problem details', () async {
        final api = _api(
          (_) async => problemBody(
            429,
            'RATE_LIMIT_EXCEEDED',
            extra: {
              'details': {'retryAfterSeconds': 120},
            },
            headers: {
              'retry-after': ['60'],
            },
          ),
        );

        final failure = await _failureOf(api.forgotPassword('a@b.co'));

        expect(failure, isA<RateLimitedFailure>());
        expect((failure as RateLimitedFailure).retryAfterSeconds, 120);
      });

      test('429 falls back to the Retry-After header', () async {
        final api = _api(
          (_) async => problemBody(
            429,
            'RATE_LIMIT_EXCEEDED',
            headers: {
              'retry-after': ['45'],
            },
          ),
        );

        final failure = await _failureOf(
          api.login(username: 'jane', password: 'secret-pass'),
        );

        expect((failure as RateLimitedFailure).retryAfterSeconds, 45);
      });

      test('400 lists the field errors', () async {
        final api = _api(
          (_) async => problemBody(
            400,
            'VALIDATION_FAILED',
            extra: {
              'errors': [
                {'field': 'email', 'message': 'Email should be valid'},
                {'field': 'username', 'message': 'Username is taken'},
              ],
            },
          ),
        );

        final failure = await _failureOf(
          api.register(
            const RegistrationData(
              username: 'jane',
              email: 'bad',
              password: 'secret-pass',
            ),
          ),
        );

        expect(failure, isA<ValidationFailure>());
        expect((failure as ValidationFailure).fieldErrors, {
          'email': 'Email should be valid',
          'username': 'Username is taken',
        });
      });

      test('connection errors and timeouts become network failures', () async {
        for (final type in [
          DioExceptionType.connectionError,
          DioExceptionType.connectionTimeout,
          DioExceptionType.receiveTimeout,
        ]) {
          final api = _api(
            (options) async =>
                throw DioException(requestOptions: options, type: type),
          );

          final failure = await _failureOf(
            api.login(username: 'jane', password: 'secret-pass'),
          );

          expect(failure, isA<NetworkFailure>(), reason: '$type');
        }
      });

      test('5xx becomes an unknown failure with the status', () async {
        final api = _api((_) async => problemBody(503, 'SERVICE_UNAVAILABLE'));

        final failure = await _failureOf(
          api.login(username: 'jane', password: 'secret-pass'),
        );

        expect((failure as UnknownFailure).statusCode, 503);
      });

      test('a malformed success body becomes an unknown failure', () async {
        final api = _api((_) async => jsonBody(200, {'accessToken': 'a'}));

        final failure = await _failureOf(
          api.login(username: 'jane', password: 'secret-pass'),
        );

        expect(failure, isA<UnknownFailure>());
      });
    });
  });

  group('ProfileApi', () {
    test('AUT-06 reads the identity from the profile endpoint', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, {
          'id': 7,
          'username': 'jane',
          'email': 'jane@example.com',
          'firstName': 'Jane',
          'lastName': null,
          'emailVerified': true,
        }),
      );
      final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
        ..httpClientAdapter = adapter;

      final profile = await ProfileApi(dio: dio).fetch();

      expect(adapter.requests.single.path, '/api/v1/users/me/profile');
      expect(profile.id, 7);
      expect(profile.username, 'jane');
      expect(profile.firstName, 'Jane');
      expect(profile.lastName, isNull);
      expect(profile.emailVerified, isTrue);
    });

    test('AUT-06 maps a 401 to invalid credentials', () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
        ..httpClientAdapter = FakeAdapter(
          (_) async => problemBody(401, 'AUTHENTICATION_FAILED'),
        );

      await expectLater(
        ProfileApi(dio: dio).fetch(),
        throwsA(isA<InvalidCredentialsFailure>()),
      );
    });
  });
}
