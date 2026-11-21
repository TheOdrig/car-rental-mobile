import 'package:car_rental_mobile/src/features/catalog/data/catalog_api.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_search_query.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_sort.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_status.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/catalog_failure.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_http.dart';

const _sortWhitelist = {
  'id',
  'licensePlate',
  'brand',
  'model',
  'productionYear',
  'price',
  'createTime',
  'rating',
};

Map<String, Object?> _car(int id, {String? image}) => {
  'id': id,
  'brand': 'Toyota',
  'model': 'Corolla',
  'productionYear': 2024,
  'price': 52.5,
  'currencyType': 'USD',
  'carStatusType': 'AVAILABLE',
  'fuelType': 'Gasoline',
  'transmissionType': 'Automatic',
  'seats': 5,
  'kilometer': 18450,
  'color': 'White',
  'notes': 'Clean',
  'imageUrl': image ?? 'https://img.test/full.jpg',
  'thumbnailUrl': 'https://img.test/thumb.jpg',
};

CatalogApi _api(FakeAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
    ..httpClientAdapter = adapter;
  return CatalogApi(dio: dio);
}

Future<CatalogFailure> _failureOf(Future<Object?> call) async {
  try {
    await call;
  } on CatalogFailure catch (failure) {
    return failure;
  }
  throw StateError('expected a CatalogFailure');
}

void main() {
  group('CatalogApi.searchCars', () {
    test('CAT-01 CAT-07 sends public status, sort, page and size 12 with no '
        'bearer', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, {
          'content': [_car(1), _car(2)],
          'page': 0,
          'size': 12,
          'totalElements': 30,
          'totalPages': 3,
        }),
      );

      final page = await _api(adapter).searchCars(const CarSearchQuery());

      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.path, '/api/v1/cars/search');
      expect(request.queryParameters, {
        'carStatusType': 'AVAILABLE',
        'sortBy': 'createTime',
        'sortDirection': 'desc',
        'page': 0,
        'size': 12,
      });
      expect(request.headers.containsKey('Authorization'), isFalse);
      expect(page.cars.map((c) => c.id), [1, 2]);
      expect(page.totalElements, 30);
      expect(page.hasMore, isTrue);
      expect(page.cars.first.thumbnailUrl, 'https://img.test/thumb.jpg');
      expect(page.cars.first.currency, 'USD');
    });

    test('CAT-02 sends the search term and every active filter', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, {
          'content': <Object?>[],
          'page': 2,
          'size': 12,
          'totalElements': 0,
          'totalPages': 0,
        }),
      );

      final page = await _api(adapter).searchCars(
        const CarSearchQuery(
          searchTerm: '  civic ',
          filters: CarFilterSelection(
            brand: 'Honda',
            bodyType: 'SUV',
            transmissionType: 'Automatic',
            fuelType: 'Hybrid',
          ),
          sort: CarSort.priceAsc,
          page: 2,
        ),
      );

      expect(adapter.requests.single.queryParameters, {
        'carStatusType': 'AVAILABLE',
        'searchTerm': 'civic',
        'brand': 'Honda',
        'bodyType': 'SUV',
        'transmissionType': 'Automatic',
        'fuelType': 'Hybrid',
        'sortBy': 'price',
        'sortDirection': 'asc',
        'page': 2,
        'size': 12,
      });
      expect(page.cars, isEmpty);
      expect(page.hasMore, isFalse);
    });

    test('every sort option maps into the API sort whitelist', () {
      for (final sort in CarSort.values) {
        expect(_sortWhitelist, contains(sort.sortBy), reason: '$sort');
        expect(['asc', 'desc'], contains(sort.sortDirection));
      }
      expect(CarSort.nameAsc.sortBy, 'brand');
      expect(CarSort.recommended.sortDirection, 'desc');
    });

    test('a malformed page body is an unknown failure', () async {
      final adapter = FakeAdapter((_) async => jsonBody(200, {'content': 1}));

      expect(
        await _failureOf(_api(adapter).searchCars(const CarSearchQuery())),
        isA<CatalogUnknownFailure>(),
      );
    });

    test('cleartext image urls are dropped when not allowed', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, {
          'content': [_car(1, image: 'http://img.test/a.jpg')],
          'page': 0,
          'size': 12,
          'totalElements': 1,
          'totalPages': 1,
        }),
      );
      final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
        ..httpClientAdapter = adapter;

      final page = await CatalogApi(
        dio: dio,
        allowCleartextImages: false,
      ).searchCars(const CarSearchQuery());
      final debug = await CatalogApi(
        dio: dio,
        allowCleartextImages: true,
      ).searchCars(const CarSearchQuery());

      expect(page.cars.single.imageUrl, isNull);
      expect(debug.cars.single.imageUrl, 'http://img.test/a.jpg');
    });

    test('non-http image urls are dropped', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, {
          'content': [_car(1, image: 'file:///etc/passwd')],
          'page': 0,
          'size': 12,
          'totalElements': 1,
          'totalPages': 1,
        }),
      );

      final page = await _api(adapter).searchCars(const CarSearchQuery());

      expect(page.cars.single.imageUrl, isNull);
    });
  });

  group('CatalogApi other endpoints', () {
    test('CAT-02 filter-options maps the four lists', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, {
          'brands': ['BMW', 'Honda'],
          'bodyTypes': ['SUV'],
          'transmissionTypes': ['Manual'],
          'fuelTypes': <String>[],
        }),
      );

      final options = await _api(adapter).filterOptions();

      expect(adapter.requests.single.path, '/api/v1/cars/filter-options');
      expect(options.brands, ['BMW', 'Honda']);
      expect(options.bodyTypes, ['SUV']);
      expect(options.transmissionTypes, ['Manual']);
      expect(options.fuelTypes, isEmpty);
    });

    test('CAT-03 car detail maps the public car', () async {
      final adapter = FakeAdapter((_) async => jsonBody(200, _car(7)));

      final car = await _api(adapter).car(7);

      expect(adapter.requests.single.path, '/api/v1/cars/7');
      expect(car.name, 'Toyota Corolla');
      expect(car.status, CarStatus.available);
      expect(car.price, 52.5);
      expect(car.kilometer, 18450);
      expect(car.imageUrl, 'https://img.test/full.jpg');
    });

    test('CAT-03 an unknown status is an unknown failure', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, {..._car(7), 'carStatusType': 'RENTED'}),
      );

      expect(
        await _failureOf(_api(adapter).car(7)),
        isA<CatalogUnknownFailure>(),
      );
    });

    test('CAT-03 similar cars map reasons and prices', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, [
          {
            'id': 9,
            'brand': 'Honda',
            'model': 'Civic',
            'productionYear': 2023,
            'dailyRate': 55,
            'totalPrice': 110.5,
            'currency': 'USD',
            'bodyType': 'Sedan',
            'similarityReasons': ['Same body type'],
            'similarityScore': 80,
          },
        ]),
      );

      final cars = await _api(adapter).similarCars(7);

      expect(adapter.requests.single.path, '/api/v1/cars/7/similar');
      expect(cars.single.dailyRate, 55);
      expect(cars.single.totalPrice, 110.5);
      expect(cars.single.similarityReasons, ['Same body type']);
    });

    test('CAT-04 calendar sends the month and maps day statuses', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, {
          'carId': 7,
          'carName': 'Toyota Corolla',
          'month': '2027-03',
          'carBlocked': false,
          'days': [
            {'date': '2027-03-01', 'status': 'AVAILABLE'},
            {'date': '2027-03-02', 'status': 'UNAVAILABLE'},
          ],
        }),
      );

      final calendar = await _api(adapter).calendar(7, '2027-03');

      final request = adapter.requests.single;
      expect(request.path, '/api/v1/cars/7/availability/calendar');
      expect(request.queryParameters, {'month': '2027-03'});
      expect(calendar.days.first.available, isTrue);
      expect(calendar.days.last.available, isFalse);
      expect(calendar.days.last.date, DateTime(2027, 3, 2));
    });

    test('CAT-04 a blocked calendar keeps its reason', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, {
          'carId': 7,
          'month': '2027-03',
          'carBlocked': true,
          'blockReason': 'Car status is: MAINTENANCE',
          'days': <Object?>[],
        }),
      );

      final calendar = await _api(adapter).calendar(7, '2027-03');

      expect(calendar.carBlocked, isTrue);
      expect(calendar.blockReason, 'Car status is: MAINTENANCE');
    });

    test('CAT-05 price preview sends ids and ISO dates and maps it', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, {
          'basePrice': 52,
          'baseTotalPrice': 208,
          'finalPrice': 196.56,
          'effectiveDailyPrice': 49.14,
          'totalSavings': 11.44,
          'combinedMultiplier': 0.945,
          'rentalDays': 4,
          'appliedModifiers': [
            {
              'strategyName': 'EARLY_BOOKING',
              'description': 'Early booking discount',
              'multiplier': 0.9,
              'isDiscount': true,
              'formattedPercentage': '-10%',
            },
          ],
        }),
      );

      final price = await _api(adapter).pricePreview(
        carId: 7,
        start: DateTime(2027, 3, 4),
        end: DateTime(2027, 3, 7),
      );

      final request = adapter.requests.single;
      expect(request.path, '/api/v1/pricing/preview');
      expect(request.queryParameters, {
        'carId': 7,
        'startDate': '2027-03-04',
        'endDate': '2027-03-07',
      });
      expect(price.rentalDays, 4);
      expect(price.finalPrice, 196.56);
      expect(price.appliedModifiers.single.isDiscount, isTrue);
      expect(price.appliedModifiers.single.formattedPercentage, '-10%');
    });
  });

  group('error mapping', () {
    test('404 problem+json is not found', () async {
      final adapter = FakeAdapter(
        (_) async => problemBody(404, 'CAR_NOT_FOUND'),
      );

      expect(
        await _failureOf(_api(adapter).car(404)),
        isA<CatalogNotFoundFailure>(),
      );
    });

    test('400 is a validation failure', () async {
      final adapter = FakeAdapter((_) async => problemBody(400, 'BAD_REQUEST'));

      expect(
        await _failureOf(
          _api(adapter).pricePreview(
            carId: 1,
            start: DateTime(2027, 3, 1),
            end: DateTime(2027, 3, 2),
          ),
        ),
        isA<CatalogValidationFailure>(),
      );
    });

    test('5xx keeps status and code', () async {
      final adapter = FakeAdapter(
        (_) async => problemBody(500, 'INTERNAL_SERVER_ERROR'),
      );

      final failure = await _failureOf(_api(adapter).filterOptions());

      expect(failure, isA<CatalogUnknownFailure>());
      expect((failure as CatalogUnknownFailure).statusCode, 500);
      expect(failure.code, 'INTERNAL_SERVER_ERROR');
    });

    test('a connection error is a network failure', () async {
      final adapter = FakeAdapter(
        (options) async => throw DioException.connectionError(
          requestOptions: options,
          reason: 'offline',
        ),
      );

      expect(
        await _failureOf(_api(adapter).filterOptions()),
        isA<CatalogNetworkFailure>(),
      );
    });
  });
}
