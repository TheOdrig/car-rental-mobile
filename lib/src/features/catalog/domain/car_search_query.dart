import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_sort.dart';
import 'package:meta/meta.dart';

const carListPageSize = 12;

@immutable
class CarSearchQuery {
  const CarSearchQuery({
    this.searchTerm = '',
    this.filters = const CarFilterSelection(),
    this.sort = CarSort.recommended,
    this.page = 0,
    this.size = carListPageSize,
  });

  final String searchTerm;
  final CarFilterSelection filters;
  final CarSort sort;
  final int page;
  final int size;

  CarSearchQuery withPage(int next) => CarSearchQuery(
    searchTerm: searchTerm,
    filters: filters,
    sort: sort,
    page: next,
    size: size,
  );
}
