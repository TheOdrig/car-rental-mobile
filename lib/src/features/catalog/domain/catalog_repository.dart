import 'package:car_rental_mobile/src/features/catalog/domain/availability_calendar.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_detail.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_page.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_search_query.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/price_preview.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/similar_car.dart';

abstract interface class CatalogRepository {
  Future<CarPage> searchCars(CarSearchQuery query);

  Future<CarFilterOptions> filterOptions();

  Future<CarDetail> car(int id);

  Future<List<SimilarCar>> similarCars(int id);

  Future<AvailabilityCalendar> calendar(int id, String month);

  Future<PricePreview> pricePreview({
    required int carId,
    required DateTime start,
    required DateTime end,
  });
}
