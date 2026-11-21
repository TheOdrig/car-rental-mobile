import 'package:car_rental_mobile/src/dev_gallery/catalog_fixture_data.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/availability_calendar.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/calendar_dates.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_detail.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_page.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_search_query.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_summary.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/catalog_failure.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/catalog_repository.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/price_preview.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/similar_car.dart';

CarSummary carNumber(int id) {
  return CarSummary(
    id: id,
    brand: 'Brand',
    model: 'Model $id',
    productionYear: 2024,
    price: 50,
    currency: 'USD',
  );
}

CarPage pageOf(
  List<CarSummary> cars, {
  int page = 0,
  int totalPages = 1,
  int? total,
}) {
  return CarPage(
    cars: cars,
    page: page,
    totalPages: totalPages,
    totalElements: total ?? cars.length,
  );
}

AvailabilityCalendar monthCalendar(
  String month, {
  Set<int> booked = const {},
  bool blocked = false,
}) {
  final first = parseApiDate('$month-01')!;
  final count = DateTime(first.year, first.month + 1, 0).day;
  return AvailabilityCalendar(
    carId: 101,
    carName: 'Toyota Corolla',
    month: month,
    carBlocked: blocked,
    days: [
      for (var day = 1; day <= count; day++)
        DayAvailability(
          date: DateTime(first.year, first.month, day),
          available: !booked.contains(day),
        ),
    ],
  );
}

class FakeCatalogRepository implements CatalogRepository {
  Future<CarPage> Function(CarSearchQuery query)? onSearch;
  Future<CarFilterOptions> Function()? onFilterOptions;
  Future<CarDetail> Function(int id)? onCar;
  Future<List<SimilarCar>> Function(int id)? onSimilar;
  Future<AvailabilityCalendar> Function(int id, String month)? onCalendar;
  Future<PricePreview> Function(int carId, DateTime start, DateTime end)?
  onPrice;

  final List<CarSearchQuery> searches = [];
  final List<String> calendarMonths = [];
  final List<(DateTime, DateTime)> priceRequests = [];
  int filterOptionRequests = 0;
  int carRequests = 0;

  @override
  Future<CarPage> searchCars(CarSearchQuery query) {
    searches.add(query);
    final handler = onSearch;
    if (handler != null) return handler(query);
    return Future.value(pageOf(fixtureCars, total: fixtureCars.length));
  }

  @override
  Future<CarFilterOptions> filterOptions() {
    filterOptionRequests++;
    final handler = onFilterOptions;
    return handler != null ? handler() : Future.value(fixtureFilterOptions);
  }

  @override
  Future<CarDetail> car(int id) {
    carRequests++;
    final handler = onCar;
    if (handler != null) return handler(id);
    return Future.value(fixtureCarDetail);
  }

  @override
  Future<List<SimilarCar>> similarCars(int id) {
    final handler = onSimilar;
    return handler != null ? handler(id) : Future.value(fixtureSimilar);
  }

  @override
  Future<AvailabilityCalendar> calendar(int id, String month) {
    calendarMonths.add(month);
    final handler = onCalendar;
    if (handler != null) return handler(id, month);
    return Future.value(
      month == '2027-03' ? fixtureCalendar() : monthCalendar(month),
    );
  }

  @override
  Future<PricePreview> pricePreview({
    required int carId,
    required DateTime start,
    required DateTime end,
  }) {
    priceRequests.add((start, end));
    final handler = onPrice;
    return handler != null
        ? handler(carId, start, end)
        : Future.value(fixturePricePreview);
  }
}

Future<T> notFound<T>() => Future.error(const CatalogNotFoundFailure());

Future<T> networkDown<T>() => Future.error(const CatalogNetworkFailure());
