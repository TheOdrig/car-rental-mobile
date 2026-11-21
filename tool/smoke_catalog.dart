import 'dart:io';

import 'package:car_rental_mobile/src/features/catalog/data/catalog_api.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/calendar_dates.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_search_query.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_sort.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/catalog_failure.dart';
import 'package:car_rental_mobile/src/network/dio_factory.dart';

var _failures = 0;

void _check(String label, bool ok, [String detail = '']) {
  if (!ok) _failures++;
  stdout.writeln(
    '${ok ? 'PASS' : 'FAIL'}  $label${detail.isEmpty ? '' : '  ($detail)'}',
  );
}

Future<void> main(List<String> args) async {
  final base = Uri.parse(args.isEmpty ? 'http://127.0.0.1:8082' : args.first);
  const loopback = {'127.0.0.1', 'localhost', '::1'};
  if (!loopback.contains(base.host)) {
    stderr.writeln('Refusing a non-loopback host: $base');
    exit(2);
  }
  stdout.writeln('This script only reads public catalog data from $base.');
  final api = CatalogApi(dio: createDio(baseUri: base));

  final first = await api.searchCars(const CarSearchQuery(size: 2));
  _check(
    'search page 0 maps cars and paging',
    first.cars.isNotEmpty &&
        first.page == 0 &&
        first.totalElements >= first.cars.length,
    '${first.cars.length} cars, total ${first.totalElements}, '
        'pages ${first.totalPages}',
  );
  _check(
    'search cars carry price, currency and image urls',
    first.cars.every(
      (car) => car.price > 0 && car.currency.isNotEmpty && car.name.isNotEmpty,
    ),
    first.cars.first.imageUrl ?? 'no image',
  );

  if (first.hasMore) {
    final second = await api.searchCars(const CarSearchQuery(size: 2, page: 1));
    final firstIds = first.cars.map((c) => c.id).toSet();
    _check(
      'search page 1 continues without repeats',
      second.page == 1 && second.cars.every((c) => !firstIds.contains(c.id)),
      '${second.cars.map((c) => c.id).toList()}',
    );
  }

  final cheap = await api.searchCars(
    const CarSearchQuery(sort: CarSort.priceAsc),
  );
  final dear = await api.searchCars(
    const CarSearchQuery(sort: CarSort.priceDesc),
  );
  _check(
    'price sort orders ascending and descending',
    cheap.cars.first.price <= cheap.cars.last.price &&
        dear.cars.first.price >= dear.cars.last.price &&
        cheap.cars.first.price <= dear.cars.first.price,
    '${cheap.cars.first.price} .. ${dear.cars.first.price}',
  );

  final byName = await api.searchCars(
    const CarSearchQuery(sort: CarSort.nameAsc),
  );
  _check(
    'name sort returns cars and the first brand is not after the last',
    byName.cars.isNotEmpty &&
        byName.cars.first.brand.toLowerCase().compareTo(
              byName.cars.last.brand.toLowerCase(),
            ) <=
            0,
    '${byName.cars.first.brand} .. ${byName.cars.last.brand}',
  );

  final options = await api.filterOptions();
  _check(
    'filter-options returns lists',
    options.brands.isNotEmpty && options.bodyTypes.isNotEmpty,
    'brands ${options.brands.length}, body ${options.bodyTypes.length}, '
        'transmission ${options.transmissionTypes.length}, '
        'fuel ${options.fuelTypes.length}',
  );

  final brand = options.brands.first;
  final filtered = await api.searchCars(
    CarSearchQuery(filters: CarFilterSelection(brand: brand)),
  );
  _check(
    'brand filter only returns that brand',
    filtered.cars.isNotEmpty && filtered.cars.every((c) => c.brand == brand),
    '$brand x${filtered.totalElements}',
  );

  final term = brand.length < 3 ? brand : brand.substring(0, 3);
  final searched = await api.searchCars(CarSearchQuery(searchTerm: term));
  _check(
    'search term narrows the list',
    searched.totalElements > 0 && searched.totalElements <= first.totalElements,
    '$term -> ${searched.totalElements}',
  );

  final id = first.cars.first.id;
  final car = await api.car(id);
  _check(
    'car detail maps',
    car.id == id && car.price > 0 && car.name.isNotEmpty,
    '${car.name} ${car.status.name}',
  );

  var similarCount = 0;
  var similarOk = true;
  for (final candidate in (await api.searchCars(
    const CarSearchQuery(size: 20),
  )).cars) {
    final similar = await api.similarCars(candidate.id);
    similarOk =
        similarOk &&
        similar.every(
          (c) =>
              c.id != candidate.id &&
              c.dailyRate > 0 &&
              c.name.isNotEmpty &&
              c.currency.isNotEmpty,
        );
    similarCount += similar.length;
  }
  _check(
    'similar cars map for the first 20 cars',
    similarOk,
    '$similarCount similar cars in total',
  );

  final now = DateTime.now();
  final calendar = await api.calendar(id, apiMonth(now));
  _check(
    'calendar maps the month',
    calendar.month == apiMonth(now) && calendar.days.isNotEmpty,
    '${calendar.days.length} days, '
        '${calendar.days.where((d) => !d.available).length} unavailable',
  );

  final start = DateTime(
    now.year,
    now.month,
    now.day,
  ).add(const Duration(days: 30));
  final end = start.add(const Duration(days: 3));
  final price = await api.pricePreview(carId: id, start: start, end: end);
  _check(
    'pricing preview for a future range maps',
    price.finalPrice > 0 && price.rentalDays >= 3,
    '${apiDate(start)}..${apiDate(end)} days ${price.rentalDays} base '
        '${price.baseTotalPrice} final ${price.finalPrice} '
        'modifiers ${price.appliedModifiers.length}',
  );

  try {
    await api.car(999999999);
    _check('unknown car is a not-found failure', false, 'no error');
  } on CatalogNotFoundFailure {
    _check('unknown car is a not-found failure', true);
  }

  if (_failures > 0) {
    stdout.writeln('$_failures check(s) failed');
    exit(1);
  }
  stdout.writeln('all catalog smoke checks passed');
}
