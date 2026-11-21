import 'package:car_rental_mobile/src/features/catalog/domain/car_summary.dart';
import 'package:meta/meta.dart';

@immutable
class CarPage {
  const CarPage({
    required this.cars,
    required this.page,
    required this.totalPages,
    required this.totalElements,
  });

  final List<CarSummary> cars;
  final int page;
  final int totalPages;
  final int totalElements;

  bool get hasMore => page + 1 < totalPages;
}
