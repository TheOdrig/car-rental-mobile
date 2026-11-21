import 'dart:io';

import 'package:car_rental_mobile/src/features/rentals/data/rental_api.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_draft.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_failure.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_http.dart';

Map<String, Object?> rentalJson(
  int id, {
  String status = 'REQUESTED',
  String createTime = '2027-03-09T14:32:00Z',
  Map<String, Object?> extra = const {},
}) => {
  'id': id,
  'carSummary': {
    'id': 101,
    'licensePlate': '34 ABC 101',
    'brand': 'Toyota',
    'model': 'Corolla',
    'thumbnailUrl': 'https://img.test/thumb.jpg',
  },
  'startDate': '2027-03-12',
  'endDate': '2027-03-15',
  'days': 4,
  'dailyPrice': 49.14,
  'totalPrice': 196.56,
  'currency': 'USD',
  'status': status,
  'originalPrice': 208,
  'totalSavings': 11.44,
  'priceAdjustments': [
    {
      'code': 'EARLY_BOOKING',
      'label': 'Early booking discount',
      'multiplier': 0.9,
      'amount': -20.8,
    },
  ],
  'notes': 'Noon pickup',
  'createTime': createTime,
  ...extra,
};

Map<String, Object?> pageJson(
  List<Map<String, Object?>> content, {
  int page = 0,
  int totalPages = 1,
}) => {
  'content': content,
  'page': page,
  'size': 100,
  'totalElements': content.length,
  'totalPages': totalPages,
};

RentalApi _api(FakeAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
    ..httpClientAdapter = adapter;
  return RentalApi(dio: dio);
}

Future<RentalFailure> _failureOf(Future<Object?> call) async {
  try {
    await call;
  } on RentalFailure catch (failure) {
    return failure;
  }
  throw StateError('expected a RentalFailure');
}

final _draft = RentalDraft(
  carId: 101,
  startDate: DateTime(2027, 3, 12),
  endDate: DateTime(2027, 3, 15),
  notes: '  Noon pickup ',
);

FakeHandler _problem(
  int status,
  String code, {
  String? detail,
  Map<String, List<String>> headers = const {},
  Map<String, Object?> extra = const {},
}) {
  return (_) async => problemBody(
    status,
    code,
    extra: {'detail': ?detail, ...extra},
    headers: headers,
  );
}

FakeHandler _throwing(DioExceptionType type, {Object? error}) {
  return (options) async =>
      throw DioException(requestOptions: options, type: type, error: error);
}

void main() {
  group('RentalApi.requestRental', () {
    test(
      'RNT-01 RNT-06 posts the draft with trimmed notes and parses 201',
      () async {
        final adapter = FakeAdapter(
          (_) async => jsonBody(201, rentalJson(1042)),
        );

        final rental = await _api(adapter).requestRental(_draft);

        final request = adapter.requests.single;
        expect(request.method, 'POST');
        expect(request.path, '/api/v1/rentals/request');
        expect(request.data, {
          'carId': 101,
          'startDate': '2027-03-12',
          'endDate': '2027-03-15',
          'notes': 'Noon pickup',
        });
        expect(
          request.headers.keys.map((key) => key.toLowerCase()),
          isNot(contains('idempotency-key')),
        );
        expect(rental.id, 1042);
        expect(rental.status, RentalStatus.requested);
        expect(rental.car?.name, 'Toyota Corolla');
        expect(rental.car?.thumbnailUrl, 'https://img.test/thumb.jpg');
        expect(rental.dailyPrice, 49.14);
        expect(rental.priceAdjustments.single.amount, -20.8);
        expect(rental.createTime, DateTime.utc(2027, 3, 9, 14, 32));
      },
    );

    test('RNT-06 omits blank notes', () async {
      final adapter = FakeAdapter((_) async => jsonBody(201, rentalJson(1042)));

      await _api(adapter).requestRental(
        RentalDraft(
          carId: 101,
          startDate: DateTime(2027, 3, 12),
          endDate: DateTime(2027, 3, 15),
          notes: '   ',
        ),
      );

      expect(
        (adapter.requests.single.data as Map<String, Object?>).containsKey(
          'notes',
        ),
        isFalse,
      );
    });

    final cases = <String, (FakeHandler, Matcher)>{
      'dates unavailable': (
        _problem(409, 'CAR_DATES_UNAVAILABLE'),
        isA<RentalDatesUnavailableFailure>(),
      ),
      'car not available': (
        _problem(
          400,
          'CAR_NOT_AVAILABLE',
          detail:
              'Car with id 101 is not available for rental. '
              'Reason: Car status is: Maintenance',
        ),
        isA<RentalCarUnavailableFailure>().having(
          (f) => f.carStatus,
          'status',
          'maintenance',
        ),
      ),
      'open limit': (
        _problem(
          409,
          'OPEN_RENTAL_REQUEST_LIMIT_EXCEEDED',
          detail: 'You already have 3 open rental requests. Cancel one.',
        ),
        isA<RentalOpenLimitFailure>().having((f) => f.limit, 'limit', 3),
      ),
      'too long': (
        _problem(
          400,
          'RENTAL_VALIDATION_FAILED',
          detail: 'Rental cannot be longer than 30 days',
        ),
        isA<RentalTooLongFailure>().having((f) => f.days, 'days', 30),
      ),
      'too far ahead': (
        _problem(
          400,
          'RENTAL_VALIDATION_FAILED',
          detail: 'Start date cannot be more than 180 days ahead',
        ),
        isA<RentalTooFarAheadFailure>().having((f) => f.days, 'days', 180),
      ),
      'start in past': (
        _problem(
          400,
          'RENTAL_VALIDATION_FAILED',
          detail: 'Start date cannot be in the past',
        ),
        isA<RentalStartInPastFailure>(),
      ),
      'end before start': (
        _problem(
          400,
          'RENTAL_VALIDATION_FAILED',
          detail: 'End date must be after start date',
        ),
        isA<RentalEndBeforeStartFailure>(),
      ),
      'other validation': (
        _problem(400, 'VALIDATION_FAILED'),
        isA<RentalValidationFailure>(),
      ),
      'rate limited with details': (
        _problem(
          429,
          'RATE_LIMIT_EXCEEDED',
          extra: {
            'details': {'retryAfterSeconds': 45},
          },
        ),
        isA<RentalRateLimitedFailure>().having(
          (f) => f.retryAfterSeconds,
          'seconds',
          45,
        ),
      ),
      'rate limited with header': (
        _problem(
          429,
          'RATE_LIMIT_EXCEEDED',
          headers: {
            'retry-after': ['12'],
          },
        ),
        isA<RentalRateLimitedFailure>().having(
          (f) => f.retryAfterSeconds,
          'seconds',
          12,
        ),
      ),
      'car not found': (
        _problem(404, 'CAR_NOT_FOUND'),
        isA<RentalNotFoundFailure>(),
      ),
      'a server error as a certain failure': (
        _problem(500, 'INTERNAL_ERROR'),
        isA<RentalUnknownFailure>().having((f) => f.statusCode, 'status', 500),
      ),
    };
    cases.forEach((name, spec) {
      test('maps $name', () async {
        final adapter = FakeAdapter(spec.$1);

        final failure = await _failureOf(_api(adapter).requestRental(_draft));

        expect(failure, spec.$2);
      });
    });

    test('RNT-01 a gateway timeout is uncertain and never retried', () async {
      final adapter = FakeAdapter(_problem(504, 'GATEWAY_TIMEOUT'));

      final failure = await _failureOf(_api(adapter).requestRental(_draft));

      expect(failure, isA<RentalUncertainFailure>());
      expect(adapter.requests, hasLength(1));
    });

    for (final status in [408, 502, 520, 521, 522, 523, 524]) {
      test('RNT-01 a $status answer after sending is uncertain', () async {
        final adapter = FakeAdapter(_problem(status, 'PROXY'));

        final failure = await _failureOf(_api(adapter).requestRental(_draft));

        expect(failure, isA<RentalUncertainFailure>());
      });
    }

    test('RNT-01 other 5xx answers stay certain', () async {
      for (final status in [500, 501, 503]) {
        final adapter = FakeAdapter(_problem(status, 'X'));

        final failure = await _failureOf(_api(adapter).requestRental(_draft));

        expect(failure, isA<RentalUnknownFailure>(), reason: '$status');
      }
    });

    test('RNT-01 a 2xx that cannot be parsed is uncertain', () async {
      final adapter = FakeAdapter((_) async => jsonBody(201, {'id': 'x'}));

      final failure = await _failureOf(_api(adapter).requestRental(_draft));

      expect(failure, isA<RentalUncertainFailure>());
    });

    for (final type in [
      DioExceptionType.receiveTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.connectionError,
    ]) {
      test('RNT-01 ${type.name} after sending is uncertain', () async {
        final adapter = FakeAdapter(
          _throwing(type, error: const SocketException('reset')),
        );

        final failure = await _failureOf(_api(adapter).requestRental(_draft));

        expect(failure, isA<RentalUncertainFailure>());
        expect(adapter.requests, hasLength(1));
      });
    }

    test('RNT-01 a connect timeout never reached the server', () async {
      final adapter = FakeAdapter(
        _throwing(DioExceptionType.connectionTimeout),
      );

      final failure = await _failureOf(_api(adapter).requestRental(_draft));

      expect(failure, isA<RentalNetworkFailure>());
    });

    test('a refused token refresh is a certain failure', () async {
      final adapter = FakeAdapter(
        _throwing(DioExceptionType.unknown, error: StateError('refresh')),
      );

      final failure = await _failureOf(_api(adapter).requestRental(_draft));

      expect(failure, isA<RentalNetworkFailure>());
    });
  });

  group('RentalApi.myRentals', () {
    test(
      'RNT-08 loads every page at size 100 sorted by createTime desc',
      () async {
        final adapter = FakeAdapter((options) async {
          final page = options.queryParameters['page'] as int;
          return jsonBody(
            200,
            pageJson(
              [rentalJson(3 - page), if (page == 1) rentalJson(3 - page)],
              page: page,
              totalPages: 3,
            ),
          );
        });

        final rentals = await _api(adapter).myRentals();

        expect(rentals.map((r) => r.id), [3, 2, 1]);
        expect(adapter.requests, hasLength(3));
        for (var i = 0; i < 3; i++) {
          final request = adapter.requests[i];
          expect(request.path, '/api/v1/rentals/me');
          expect(request.queryParameters, {
            'page': i,
            'size': 100,
            'sort': 'createTime,desc',
          });
        }
      },
    );

    test('a single page makes a single request', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, pageJson([rentalJson(1)])),
      );

      expect(await _api(adapter).myRentals(), hasLength(1));
      expect(adapter.requests, hasLength(1));
    });

    test('an empty account is an empty list', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, pageJson(const [], totalPages: 0)),
      );

      expect(await _api(adapter).myRentals(), isEmpty);
    });

    test('a failing later page fails the whole load', () async {
      final adapter = FakeAdapter((options) async {
        if (options.queryParameters['page'] == 1) {
          return jsonBody(500, {'code': 'X'});
        }
        return jsonBody(200, pageJson([rentalJson(1)], totalPages: 2));
      });

      final failure = await _failureOf(_api(adapter).myRentals());

      expect(failure, isA<RentalUnknownFailure>());
    });

    test('a read timeout is a plain network failure, not uncertain', () async {
      final adapter = FakeAdapter(_throwing(DioExceptionType.receiveTimeout));

      final failure = await _failureOf(_api(adapter).myRentals());

      expect(failure, isA<RentalNetworkFailure>());
    });

    test('a malformed rental is rejected', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, pageJson([rentalJson(1, status: 'WAT')])),
      );

      final failure = await _failureOf(_api(adapter).myRentals());

      expect(failure, isA<RentalUnknownFailure>());
    });
  });

  group('RentalApi.rental and cancelRental', () {
    test('RNT-03 reads one rental with payment fields', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(
          200,
          rentalJson(
            7,
            status: 'CONFIRMED',
            extra: {
              'paymentStatus': 'AUTHORIZED',
              'paymentOpensOn': '2027-03-11',
              'paymentDueBy': '2027-03-11T18:00:00Z',
              'cancelledBy': 'ADMIN',
            },
          ),
        ),
      );

      final rental = await _api(adapter).rental(7);

      expect(adapter.requests.single.path, '/api/v1/rentals/7');
      expect(rental.status, RentalStatus.confirmed);
      expect(rental.paymentStatus, RentalPaymentStatus.authorized);
      expect(rental.paymentOpensOn, DateTime(2027, 3, 11));
      expect(rental.cancelledBy, CancelledBy.admin);
    });

    test('RNT-03 a missing rental is not found', () async {
      final adapter = FakeAdapter(_problem(404, 'RENTAL_NOT_FOUND'));

      final failure = await _failureOf(_api(adapter).rental(9));

      expect(failure, isA<RentalNotFoundFailure>());
    });

    test('RNT-04 cancel posts to the cancel endpoint', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(
          200,
          rentalJson(
            7,
            status: 'CANCELLED',
            extra: {'cancelledBy': 'CUSTOMER'},
          ),
        ),
      );

      final rental = await _api(adapter).cancelRental(7);

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/api/v1/rentals/7/cancel');
      expect(rental.status, RentalStatus.cancelled);
      expect(rental.cancelledBy, CancelledBy.customer);
    });

    test('RNT-04 RNT-07 cancel not allowed is mapped', () async {
      final adapter = FakeAdapter(_problem(400, 'RENTAL_CANCEL_NOT_ALLOWED'));

      final failure = await _failureOf(_api(adapter).cancelRental(7));

      expect(failure, isA<RentalCancelNotAllowedFailure>());
    });

    test(
      'a cancel that times out is a network failure and not retried',
      () async {
        final adapter = FakeAdapter(_throwing(DioExceptionType.receiveTimeout));

        final failure = await _failureOf(_api(adapter).cancelRental(7));

        expect(failure, isA<RentalNetworkFailure>());
        expect(adapter.requests, hasLength(1));
      },
    );
  });

  test('a non-JSON error body still maps by status', () async {
    final adapter = FakeAdapter(
      (_) async => ResponseBody.fromString(
        'bad gateway',
        502,
        headers: {
          Headers.contentTypeHeader: ['text/plain'],
        },
      ),
    );

    final failure = await _failureOf(_api(adapter).rental(1));

    expect(
      failure,
      isA<RentalUnknownFailure>().having((f) => f.statusCode, 'status', 502),
    );
  });
}
