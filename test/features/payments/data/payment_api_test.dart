import 'dart:io';

import 'package:car_rental_mobile/src/features/payments/data/payment_api.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_failure.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_http.dart';

Map<String, Object?> intentJson({
  String status = 'PENDING',
  Object? publishableKey = 'pk_test_abc',
  Map<String, Object?> extra = const {},
}) => {
  'paymentId': 501,
  'rentalId': 1041,
  'paymentIntentId': 'pi_3Fixture',
  'clientSecret': 'pi_3Fixture_secret_x',
  'publishableKey': publishableKey,
  'status': status,
  'amount': 356,
  'currency': 'USD',
  ...extra,
};

Map<String, Object?> summaryJson({
  String status = 'AUTHORIZED',
  Map<String, Object?> extra = const {},
}) => {
  'paymentId': 501,
  'rentalId': 1041,
  'status': status,
  'amount': 356.5,
  'currency': 'USD',
  ...extra,
};

PaymentApi _api(FakeAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
    ..httpClientAdapter = adapter;
  return PaymentApi(dio: dio);
}

Future<PaymentFailure> _failureOf(Future<Object?> call) async {
  try {
    await call;
  } on PaymentFailure catch (failure) {
    return failure;
  }
  throw StateError('expected a PaymentFailure');
}

void main() {
  group('createPaymentIntent (PAY-01)', () {
    test(
      'posts to the rental payment-intent path and parses the result',
      () async {
        final adapter = FakeAdapter((_) async => jsonBody(200, intentJson()));

        final intent = await _api(adapter).createPaymentIntent(1041);

        expect(adapter.requests.single.method, 'POST');
        expect(
          adapter.requests.single.path,
          '/api/v1/rentals/1041/payment-intent',
        );
        expect(intent.paymentId, 501);
        expect(intent.rentalId, 1041);
        expect(intent.clientSecret, 'pi_3Fixture_secret_x');
        expect(intent.publishableKey, 'pk_test_abc');
        expect(intent.status, RentalPaymentStatus.pending);
        expect(intent.amount, 356);
        expect(intent.currency, 'USD');
        expect(intent.isSecured, isFalse);
      },
    );

    test('PAY-05 the dev stub answer is secured with an empty key', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(
          200,
          intentJson(status: 'AUTHORIZED', publishableKey: null),
        ),
      );

      final intent = await _api(adapter).createPaymentIntent(1041);

      expect(intent.isSecured, isTrue);
      expect(intent.publishableKey, isNull);
    });

    test('an unparsable 2xx is uncertain', () async {
      for (final body in <Object?>[
        {'status': 'PENDING'},
        intentJson(status: 'WHAT'),
        intentJson(extra: {'clientSecret': ''}),
        'nope',
      ]) {
        final adapter = FakeAdapter((_) async => jsonBody(200, body));
        expect(
          await _failureOf(_api(adapter).createPaymentIntent(1)),
          isA<PaymentUncertainFailure>(),
        );
      }
    });

    final cases = <String, (ResponseBody Function(), Matcher)>{
      'window not open with the date': (
        () => problemBody(
          409,
          'PAYMENT_WINDOW_NOT_OPEN',
          extra: {
            'details': {'paymentOpensOn': '2027-03-15'},
          },
        ),
        isA<PaymentWindowNotOpenFailure>().having(
          (f) => f.opensOn,
          'opensOn',
          DateTime(2027, 3, 15),
        ),
      ),
      'window not open without a usable date': (
        () => problemBody(
          409,
          'PAYMENT_WINDOW_NOT_OPEN',
          extra: {
            'details': {'paymentOpensOn': 'soon'},
          },
        ),
        isA<PaymentWindowNotOpenFailure>().having(
          (f) => f.opensOn,
          'opensOn',
          isNull,
        ),
      ),
      'deadline passed': (
        () => problemBody(409, 'PAYMENT_DEADLINE_PASSED'),
        isA<PaymentDeadlinePassedFailure>(),
      ),
      'not confirmed': (
        () => problemBody(400, 'INVALID_RENTAL_STATE'),
        isA<PaymentNotConfirmedFailure>(),
      ),
      'conflict': (
        () => problemBody(409, 'INVALID_PAYMENT_STATE'),
        isA<PaymentConflictFailure>(),
      ),
      'not found': (
        () => problemBody(404, 'RENTAL_NOT_FOUND'),
        isA<PaymentNotFoundFailure>(),
      ),
      'forbidden is not found': (
        () => problemBody(403, 'ACCESS_DENIED'),
        isA<PaymentNotFoundFailure>(),
      ),
      'rate limited with details': (
        () => problemBody(
          429,
          'RATE_LIMIT_EXCEEDED',
          extra: {
            'details': {'retryAfterSeconds': 45},
          },
        ),
        isA<PaymentRateLimitedFailure>().having(
          (f) => f.retryAfterSeconds,
          'seconds',
          45,
        ),
      ),
      'rate limited with the header': (
        () => problemBody(
          429,
          'RATE_LIMIT_EXCEEDED',
          headers: {
            'retry-after': ['30'],
          },
        ),
        isA<PaymentRateLimitedFailure>().having(
          (f) => f.retryAfterSeconds,
          'seconds',
          30,
        ),
      ),
      'server error': (
        () => problemBody(503, 'STRIPE_INTEGRATION_ERROR'),
        isA<PaymentUnavailableFailure>(),
      ),
      'unexpected status': (
        () => problemBody(422, 'VALIDATION_FAILED'),
        isA<PaymentUnknownFailure>().having((f) => f.statusCode, 'status', 422),
      ),
    };
    cases.forEach((name, spec) {
      test('maps $name', () async {
        final adapter = FakeAdapter((_) async => spec.$1());
        expect(
          await _failureOf(_api(adapter).createPaymentIntent(1041)),
          spec.$2,
        );
      });
    });

    test(
      'a timeout or lost connection is unavailable, the call is idempotent',
      () async {
        for (final type in [
          DioExceptionType.receiveTimeout,
          DioExceptionType.connectionError,
          DioExceptionType.connectionTimeout,
        ]) {
          final adapter = FakeAdapter(
            (options) =>
                throw DioException(requestOptions: options, type: type),
          );
          expect(
            await _failureOf(_api(adapter).createPaymentIntent(1)),
            isA<PaymentUnavailableFailure>(),
            reason: '$type',
          );
        }
        final adapter = FakeAdapter(
          (options) => throw DioException(
            requestOptions: options,
            type: DioExceptionType.unknown,
            error: const SocketException('down'),
          ),
        );
        expect(
          await _failureOf(_api(adapter).createPaymentIntent(1)),
          isA<PaymentUnavailableFailure>(),
        );
      },
    );
  });

  group('getPayment (PAY-03)', () {
    test('reads the summary with a refund and a failure reason', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(
          200,
          summaryJson(
            status: 'FAILED',
            extra: {'refundedAmount': 12.25, 'failureReason': 'Declined'},
          ),
        ),
      );

      final summary = await _api(adapter).getPayment(1041);

      expect(adapter.requests.single.method, 'GET');
      expect(adapter.requests.single.path, '/api/v1/rentals/1041/payment');
      expect(summary.status, RentalPaymentStatus.failed);
      expect(summary.amount, 356.5);
      expect(summary.refundedAmount, 12.25);
      expect(summary.failureReason, 'Declined');
    });

    test('a missing refund and reason stay null', () async {
      final adapter = FakeAdapter((_) async => jsonBody(200, summaryJson()));

      final summary = await _api(adapter).getPayment(1041);

      expect(summary.refundedAmount, isNull);
      expect(summary.failureReason, isNull);
    });

    test('404 is not found and the transport failures are uncertain', () async {
      final missing = FakeAdapter(
        (_) async => problemBody(404, 'PAYMENT_NOT_FOUND'),
      );
      expect(
        await _failureOf(_api(missing).getPayment(1)),
        isA<PaymentNotFoundFailure>(),
      );
      final gateway = FakeAdapter((_) async => problemBody(502, 'BAD_GATEWAY'));
      expect(
        await _failureOf(_api(gateway).getPayment(1)),
        isA<PaymentUncertainFailure>(),
      );
      final timeout = FakeAdapter(
        (options) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.receiveTimeout,
        ),
      );
      expect(
        await _failureOf(_api(timeout).getPayment(1)),
        isA<PaymentUncertainFailure>(),
      );
    });

    test('an unparsable 2xx is uncertain', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, summaryJson(status: 'WHAT')),
      );
      expect(
        await _failureOf(_api(adapter).getPayment(1)),
        isA<PaymentUncertainFailure>(),
      );
    });
  });
}
