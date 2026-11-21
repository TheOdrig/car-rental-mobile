import 'package:car_rental_mobile/src/features/catalog/data/catalog_failure_mapper.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/availability_calendar.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/calendar_dates.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_detail.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_page.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_search_query.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_status.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_summary.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/catalog_failure.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/catalog_repository.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/price_preview.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/similar_car.dart';
import 'package:dio/dio.dart';

const _publicStatus = 'AVAILABLE';
const _isRelease = bool.fromEnvironment('dart.vm.product');

class CatalogApi implements CatalogRepository {
  CatalogApi({required this._dio, this.allowCleartextImages = !_isRelease});

  final Dio _dio;
  final bool allowCleartextImages;

  @override
  Future<CarPage> searchCars(CarSearchQuery query) async {
    final term = query.searchTerm.trim();
    final data = await _get('/api/v1/cars/search', {
      'carStatusType': _publicStatus,
      if (term.isNotEmpty) 'searchTerm': term,
      for (final entry in query.filters.active)
        _filterParam(entry.key): entry.value,
      'sortBy': query.sort.sortBy,
      'sortDirection': query.sort.sortDirection,
      'page': query.page,
      'size': query.size,
    });
    final map = _asMap(data);
    final content = map['content'];
    final page = map['page'];
    final totalPages = map['totalPages'];
    final totalElements = map['totalElements'];
    if (content is! List<dynamic> ||
        page is! num ||
        totalPages is! num ||
        totalElements is! num) {
      throw const CatalogUnknownFailure();
    }
    return CarPage(
      cars: [
        for (final item in content)
          _summary(_asMap(item), allowCleartextImages),
      ],
      page: page.toInt(),
      totalPages: totalPages.toInt(),
      totalElements: totalElements.toInt(),
    );
  }

  @override
  Future<CarFilterOptions> filterOptions() async {
    final map = _asMap(await _get('/api/v1/cars/filter-options'));
    return CarFilterOptions(
      brands: _strings(map['brands']),
      bodyTypes: _strings(map['bodyTypes']),
      transmissionTypes: _strings(map['transmissionTypes']),
      fuelTypes: _strings(map['fuelTypes']),
    );
  }

  @override
  Future<CarDetail> car(int id) async {
    final map = _asMap(await _get('/api/v1/cars/$id'));
    final status = CarStatus.fromApi(_string(map['carStatusType']));
    if (status == null) throw const CatalogUnknownFailure();
    return CarDetail(
      id: _int(map['id']),
      brand: _requiredString(map['brand']),
      model: _requiredString(map['model']),
      productionYear: _int(map['productionYear']),
      price: _double(map['price']),
      currency: _requiredString(map['currencyType']),
      status: status,
      fuelType: _string(map['fuelType']),
      transmissionType: _string(map['transmissionType']),
      seats: _intOrNull(map['seats']),
      kilometer: _intOrNull(map['kilometer']),
      color: _string(map['color']),
      notes: _string(map['notes']),
      imageUrl: _imageUrl(map['imageUrl'], allowCleartextImages),
    );
  }

  @override
  Future<List<SimilarCar>> similarCars(int id) async {
    final data = await _get('/api/v1/cars/$id/similar');
    if (data is! List<dynamic>) throw const CatalogUnknownFailure();
    return [
      for (final item in data) _similar(_asMap(item), allowCleartextImages),
    ];
  }

  @override
  Future<AvailabilityCalendar> calendar(int id, String month) async {
    final map = _asMap(
      await _get('/api/v1/cars/$id/availability/calendar', {'month': month}),
    );
    final days = map['days'];
    if (days is! List<dynamic>) throw const CatalogUnknownFailure();
    return AvailabilityCalendar(
      carId: _int(map['carId']),
      carName: _string(map['carName']) ?? '',
      month: _requiredString(map['month']),
      carBlocked: map['carBlocked'] == true,
      blockReason: _string(map['blockReason']),
      days: [for (final item in days) _day(_asMap(item))],
    );
  }

  @override
  Future<PricePreview> pricePreview({
    required int carId,
    required DateTime start,
    required DateTime end,
  }) async {
    final map = _asMap(
      await _get('/api/v1/pricing/preview', {
        'carId': carId,
        'startDate': apiDate(start),
        'endDate': apiDate(end),
      }),
    );
    final modifiers = map['appliedModifiers'];
    return PricePreview(
      basePrice: _double(map['basePrice']),
      baseTotalPrice: _double(map['baseTotalPrice']),
      finalPrice: _double(map['finalPrice']),
      effectiveDailyPrice: _double(map['effectiveDailyPrice']),
      totalSavings: _doubleOrZero(map['totalSavings']),
      combinedMultiplier: _doubleOrZero(map['combinedMultiplier']),
      rentalDays: _int(map['rentalDays']),
      appliedModifiers: modifiers is List<dynamic>
          ? [for (final item in modifiers) _modifier(_asMap(item))]
          : const [],
    );
  }

  Future<Object?> _get(
    String path, [
    Map<String, Object> query = const {},
  ]) async {
    try {
      final response = await _dio.get<Object?>(
        path,
        queryParameters: query.isEmpty ? null : query,
      );
      return response.data;
    } on DioException catch (error) {
      throw mapCatalogException(error);
    }
  }
}

String _filterParam(CarFilterKey key) => switch (key) {
  CarFilterKey.brand => 'brand',
  CarFilterKey.bodyType => 'bodyType',
  CarFilterKey.transmissionType => 'transmissionType',
  CarFilterKey.fuelType => 'fuelType',
};

CarSummary _summary(Map<String, dynamic> map, bool cleartext) {
  return CarSummary(
    id: _int(map['id']),
    brand: _requiredString(map['brand']),
    model: _requiredString(map['model']),
    productionYear: _int(map['productionYear']),
    price: _double(map['price']),
    currency: _requiredString(map['currencyType']),
    fuelType: _string(map['fuelType']),
    transmissionType: _string(map['transmissionType']),
    seats: _intOrNull(map['seats']),
    imageUrl: _imageUrl(map['imageUrl'], cleartext),
    thumbnailUrl: _imageUrl(map['thumbnailUrl'], cleartext),
  );
}

SimilarCar _similar(Map<String, dynamic> map, bool cleartext) {
  return SimilarCar(
    id: _int(map['id']),
    brand: _requiredString(map['brand']),
    model: _requiredString(map['model']),
    productionYear: _int(map['productionYear']),
    dailyRate: _double(map['dailyRate']),
    totalPrice: _double(map['totalPrice']),
    currency: _requiredString(map['currency']),
    bodyType: _string(map['bodyType']),
    imageUrl: _imageUrl(map['imageUrl'], cleartext),
    similarityReasons: _strings(map['similarityReasons']),
  );
}

DayAvailability _day(Map<String, dynamic> map) {
  final date = parseApiDate(map['date']);
  if (date == null) throw const CatalogUnknownFailure();
  return DayAvailability(date: date, available: map['status'] == 'AVAILABLE');
}

PriceModifier _modifier(Map<String, dynamic> map) {
  return PriceModifier(
    strategyName: _string(map['strategyName']) ?? '',
    description: _requiredString(map['description']),
    multiplier: _doubleOrZero(map['multiplier']),
    isDiscount: map['isDiscount'] == true,
    formattedPercentage: _string(map['formattedPercentage']) ?? '',
  );
}

Map<String, dynamic> _asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  throw const CatalogUnknownFailure();
}

String? _string(Object? value) {
  return value is String && value.isNotEmpty ? value : null;
}

String _requiredString(Object? value) {
  return _string(value) ?? (throw const CatalogUnknownFailure());
}

List<String> _strings(Object? value) {
  if (value is! List<dynamic>) return const [];
  return [
    for (final item in value)
      if (item is String && item.isNotEmpty) item,
  ];
}

int _int(Object? value) {
  return value is num ? value.toInt() : throw const CatalogUnknownFailure();
}

int? _intOrNull(Object? value) => value is num ? value.toInt() : null;

double _double(Object? value) {
  return value is num ? value.toDouble() : throw const CatalogUnknownFailure();
}

double _doubleOrZero(Object? value) => value is num ? value.toDouble() : 0;

String? _imageUrl(Object? value, bool cleartext) {
  final text = _string(value);
  if (text == null) return null;
  final uri = Uri.tryParse(text);
  if (uri == null || !uri.hasAuthority) return null;
  return uri.scheme == 'https' || (cleartext && uri.scheme == 'http')
      ? text
      : null;
}
