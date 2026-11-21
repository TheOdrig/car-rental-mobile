import 'dart:io';

import 'package:car_rental_mobile/src/features/damages/data/damage_api.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_failure.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_http.dart';

Map<String, Object?> damageJson(
  int id, {
  String status = 'CHARGED',
  Map<String, Object?> extra = const {},
}) => {
  'id': id,
  'rentalId': 1041,
  'carId': 101,
  'carLicensePlate': '34 ABC 101',
  'carSummary': {
    'id': 101,
    'brand': 'Toyota',
    'model': 'Corolla',
    'licensePlate': '34 ABC 101',
  },
  'description': 'Deep scratch along the front bumper.',
  'category': 'SCRATCH',
  'severity': 'MODERATE',
  'status': status,
  'damageLocation': 'Front bumper',
  'reportedAt': '2027-03-02T16:10:00Z',
  'currency': 'USD',
  'repairCostEstimate': 420,
  'customerLiability': 280.5,
  'insuranceCoverage': true,
  'assessedAt': '2027-03-04T10:05:00Z',
  'photos': [
    {
      'id': 9001,
      'fileName': 'front-bumper-1.jpg',
      'secureUrl': '/api/v1/files/damage-photos/p-9001.jpg',
      'fileSize': 412001,
      'uploadedAt': '2027-03-02T16:20:00Z',
    },
  ],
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

DamageApi _api(FakeAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
    ..httpClientAdapter = adapter;
  return DamageApi(dio: dio);
}

Future<DamageFailure> _failureOf(Future<Object?> call) async {
  try {
    await call;
  } on DamageFailure catch (failure) {
    return failure;
  }
  throw StateError('expected a DamageFailure');
}

ResponseBody _problem(int status, String code, String detail) => jsonBody(
  status,
  {'status': status, 'code': code, 'detail': detail},
  contentType: 'application/problem+json',
);

DioException _dioError(
  RequestOptions options,
  DioExceptionType type, {
  Object? error,
}) => DioException(requestOptions: options, type: type, error: error);

void main() {
  group('DMG-01 damage list', () {
    test(
      'D-32 loads every page at size 100 sorted by reportedAt desc',
      () async {
        final adapter = FakeAdapter((options) async {
          final page = options.queryParameters['page'] as int;
          return jsonBody(
            200,
            page == 0
                ? pageJson([damageJson(1), damageJson(2)], totalPages: 2)
                : pageJson(
                    [damageJson(2), damageJson(3)],
                    page: 1,
                    totalPages: 2,
                  ),
          );
        });

        final damages = await _api(adapter).myDamages();

        expect(damages.map((d) => d.id), [1, 2, 3]);
        expect(adapter.requests, hasLength(2));
        for (final request in adapter.requests) {
          expect(request.path, '/api/v1/damages/me');
          expect(request.queryParameters['size'], 100);
          expect(request.queryParameters['sort'], 'reportedAt,desc');
        }
        expect(adapter.requests.map((r) => r.queryParameters['page']), [0, 1]);
      },
    );

    test('an empty list is an empty result', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, pageJson(const [], totalPages: 0)),
      );

      expect(await _api(adapter).myDamages(), isEmpty);
    });

    test('a malformed page is an unknown failure', () async {
      final adapter = FakeAdapter((_) async => jsonBody(200, {'content': 1}));

      expect(
        await _failureOf(_api(adapter).myDamages()),
        isA<DamageUnknownFailure>(),
      );
    });

    test('a 500 and a lost connection map to unknown and network', () async {
      final server = FakeAdapter(
        (_) async => _problem(500, 'INTERNAL_SERVER_ERROR', 'Boom'),
      );
      final lost = FakeAdapter(
        (o) async => throw _dioError(o, DioExceptionType.connectionError),
      );

      expect(
        await _failureOf(_api(server).myDamages()),
        isA<DamageUnknownFailure>(),
      );
      expect(
        await _failureOf(_api(lost).myDamages()),
        isA<DamageNetworkFailure>(),
      );
    });
  });

  group('DMG-01 damage detail', () {
    test('parses the report, the car and the photo URLs', () async {
      final adapter = FakeAdapter((_) async => jsonBody(200, damageJson(2201)));

      final damage = await _api(adapter).damage(2201);

      expect(adapter.requests.single.path, '/api/v1/damages/2201');
      expect(damage.status, DamageStatus.charged);
      expect(damage.category, DamageCategory.scratch);
      expect(damage.severity, DamageSeverity.moderate);
      expect(damage.car?.brand, 'Toyota');
      expect(damage.customerLiability, 280.5);
      expect(damage.insuranceCoverage, isTrue);
      expect(damage.reportedAt, DateTime.utc(2027, 3, 2, 16, 10));
      expect(damage.photos.single.id, 9001);
      expect(
        damage.photos.single.url,
        '/api/v1/files/damage-photos/p-9001.jpg',
      );
      expect(damage.photos.single.fileName, 'front-bumper-1.jpg');
    });

    test('DMG-03 absolute photo URLs are kept as given', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(
          200,
          damageJson(
            1,
            extra: {
              'photos': [
                {
                  'id': 1,
                  'fileName': 'a.jpg',
                  'secureUrl': 'https://r2.example.com/p/a.jpg?X-Sig=1',
                },
                {'id': 2, 'fileName': 'no-url.jpg'},
              ],
            },
          ),
        ),
      );

      final damage = await _api(adapter).damage(1);

      expect(damage.photos, hasLength(1));
      expect(
        damage.photos.single.url,
        'https://r2.example.com/p/a.jpg?X-Sig=1',
      );
    });

    test('an optional-field-free report parses', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, {
          'id': 2202,
          'rentalId': 1037,
          'carId': 102,
          'carLicensePlate': '06 BMW 320',
          'description': 'Dent.',
          'category': 'DENT',
          'status': 'REPORTED',
          'reportedAt': '2027-03-08T09:40:00Z',
        }),
      );

      final damage = await _api(adapter).damage(2202);

      expect(damage.severity, isNull);
      expect(damage.repairCostEstimate, isNull);
      expect(damage.photos, isEmpty);
      expect(damage.car, isNull);
    });

    test('a dispute and a resolution parse', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(
          200,
          damageJson(
            5,
            status: 'RESOLVED',
            extra: {
              'disputeReason': 'Worn tire',
              'disputeComments': 'See pickup photos',
              'disputedAt': '2027-03-06T08:00:00Z',
              'originalLiability': 280,
              'customerLiability': 140,
              'refundAmount': 140,
              'resolutionNotes': 'Partly accepted',
              'resolvedAt': '2027-03-09T10:00:00Z',
            },
          ),
        ),
      );

      final damage = await _api(adapter).damage(5);

      expect(damage.status, DamageStatus.resolved);
      expect(damage.refundAmount, 140);
      expect(damage.disputeReason, 'Worn tire');
      expect(damage.resolutionNotes, 'Partly accepted');
      expect(damage.resolvedAt, DateTime.utc(2027, 3, 9, 10));
    });

    test('an unknown status is an unknown failure', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, damageJson(1, status: 'EXPLODED')),
      );

      expect(
        await _failureOf(_api(adapter).damage(1)),
        isA<DamageUnknownFailure>(),
      );
    });

    test('a 404 is not found, a 500 is unknown', () async {
      final missing = FakeAdapter(
        (_) async => _problem(404, 'DAMAGE_REPORT_ERROR', 'Not found'),
      );
      final server = FakeAdapter(
        (_) async => _problem(500, 'INTERNAL_SERVER_ERROR', 'Boom'),
      );

      expect(
        await _failureOf(_api(missing).damage(1)),
        isA<DamageNotFoundFailure>(),
      );
      expect(
        await _failureOf(_api(server).damage(1)),
        isA<DamageUnknownFailure>(),
      );
    });
  });

  group('DMG-02 dispute', () {
    test('posts the trimmed reason and comments', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(201, {'damageId': 2201, 'status': 'DISPUTED'}),
      );

      await _api(adapter)
          .dispute(2201, reason: '  Worn tire  ', comments: ' See photos ');

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/api/v1/damages/2201/dispute');
      expect(request.data, {'reason': 'Worn tire', 'comments': 'See photos'});
    });

    test('empty comments are omitted', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(201, {'damageId': 2201, 'status': 'DISPUTED'}),
      );

      await _api(adapter).dispute(2201, reason: 'Worn', comments: '   ');

      expect(adapter.requests.single.data, {'reason': 'Worn'});
    });

    test('D-33 a 400 DAMAGE_DISPUTE_ERROR keeps the API message', () async {
      final adapter = FakeAdapter(
        (_) async => _problem(
          400,
          'DAMAGE_DISPUTE_ERROR',
          'Cannot create dispute in current status: DISPUTED',
        ),
      );

      final failure = await _failureOf(_api(adapter).dispute(1, reason: 'x'));

      expect(failure, isA<DamageDisputeRejectedFailure>());
      expect(
        (failure as DamageDisputeRejectedFailure).message,
        'Cannot create dispute in current status: DISPUTED',
      );
    });

    test(
      'a 404 is not found and a plain 400 is a validation failure',
      () async {
        final missing = FakeAdapter(
          (_) async => _problem(404, 'DAMAGE_REPORT_ERROR', 'Not found'),
        );
        final invalid = FakeAdapter(
          (_) async => _problem(400, 'VALIDATION_FAILED', 'Validation failed'),
        );

        expect(
          await _failureOf(_api(missing).dispute(1, reason: 'x')),
          isA<DamageNotFoundFailure>(),
        );
        expect(
          await _failureOf(_api(invalid).dispute(1, reason: 'x')),
          isA<DamageValidationFailure>(),
        );
      },
    );

    test('RNT-01 style: timeouts, 502 and 520 to 524 are uncertain', () async {
      for (final type in [
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
        DioExceptionType.connectionError,
      ]) {
        final adapter = FakeAdapter((o) async => throw _dioError(o, type));
        expect(
          await _failureOf(_api(adapter).dispute(1, reason: 'x')),
          isA<DamageUncertainFailure>(),
          reason: '$type',
        );
      }
      final socket = FakeAdapter(
        (o) async => throw _dioError(
          o,
          DioExceptionType.unknown,
          error: const SocketException('reset'),
        ),
      );
      expect(
        await _failureOf(_api(socket).dispute(1, reason: 'x')),
        isA<DamageUncertainFailure>(),
      );
      for (final status in [408, 502, 504, 520, 522, 524]) {
        final adapter = FakeAdapter((_) async => jsonBody(status, null));
        expect(
          await _failureOf(_api(adapter).dispute(1, reason: 'x')),
          isA<DamageUncertainFailure>(),
          reason: '$status',
        );
      }
    });

    test('an unparseable 2xx is uncertain', () async {
      final adapter = FakeAdapter(
        (_) async => ResponseBody.fromString(
          'not json',
          201,
          headers: {
            Headers.contentTypeHeader: ['text/plain'],
          },
        ),
      );

      expect(
        await _failureOf(_api(adapter).dispute(1, reason: 'x')),
        isA<DamageUncertainFailure>(),
      );
    });

    test('a 500 is an unknown failure, not uncertain', () async {
      final adapter = FakeAdapter(
        (_) async => _problem(500, 'INTERNAL_SERVER_ERROR', 'Boom'),
      );

      expect(
        await _failureOf(_api(adapter).dispute(1, reason: 'x')),
        isA<DamageUnknownFailure>(),
      );
    });

    test('a connect timeout before sending is not uncertain', () async {
      final adapter = FakeAdapter(
        (o) async => throw _dioError(o, DioExceptionType.connectionTimeout),
      );

      expect(
        await _failureOf(_api(adapter).dispute(1, reason: 'x')),
        isA<DamageNetworkFailure>(),
      );
    });
  });
}
