import 'dart:async';

import 'package:car_rental_mobile/src/features/catalog/application/car_list_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/application/filter_options_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_page.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_sort.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_catalog_repository.dart';

const _debounce = Duration(milliseconds: 20);

Future<void> _pastDebounce() => Future<void>.delayed(_debounce * 4);

void main() {
  late FakeCatalogRepository repository;
  late CarListCubit cubit;

  setUp(() {
    repository = FakeCatalogRepository();
    cubit = CarListCubit(repository: repository, searchDebounce: _debounce);
  });

  tearDown(() => cubit.close());

  group('CarListCubit', () {
    test('CAT-01 CAT-07 load fetches page 0 of 12 and becomes ready', () async {
      repository.onSearch = (_) async =>
          pageOf([carNumber(1), carNumber(2)], totalPages: 3, total: 30);

      final phases = <CarListPhase>[];
      final subscription = cubit.stream.listen((s) => phases.add(s.phase));
      await cubit.load();
      await pumpEventQueue();
      await subscription.cancel();

      expect(phases, [CarListPhase.loading, CarListPhase.ready]);
      expect(cubit.state.cars.map((c) => c.id), [1, 2]);
      expect(cubit.state.total, 30);
      expect(cubit.state.hasMore, isTrue);
      expect(repository.searches.single.page, 0);
      expect(repository.searches.single.size, 12);
    });

    test('a failed load shows the failure and retry recovers', () async {
      repository.onSearch = (_) => networkDown();
      await cubit.load();
      expect(cubit.state.phase, CarListPhase.failure);

      repository.onSearch = null;
      await cubit.load();

      expect(cubit.state.phase, CarListPhase.ready);
      expect(cubit.state.cars, isNotEmpty);
    });

    test(
      'CAT-07 loadMore appends the next page and stops at the end',
      () async {
        repository.onSearch = (query) async => switch (query.page) {
          0 => pageOf(
            [for (var i = 1; i <= 12; i++) carNumber(i)],
            totalPages: 2,
            total: 15,
          ),
          _ => pageOf(
            [for (var i = 13; i <= 15; i++) carNumber(i)],
            page: 1,
            totalPages: 2,
            total: 15,
          ),
        };
        await cubit.load();
        expect(cubit.state.hasMore, isTrue);

        final loadingFlags = <bool>[];
        final subscription = cubit.stream.listen(
          (s) => loadingFlags.add(s.loadingMore),
        );
        await cubit.loadMore();
        await pumpEventQueue();
        await subscription.cancel();

        expect(loadingFlags, [true, false]);
        expect(cubit.state.cars.length, 15);
        expect(cubit.state.cars.last.id, 15);
        expect(cubit.state.hasMore, isFalse);
        expect(repository.searches.last.page, 1);

        final requests = repository.searches.length;
        await cubit.loadMore();
        expect(repository.searches.length, requests);
      },
    );

    test(
      'loadMore ignores a concurrent call and dedupes repeated ids',
      () async {
        final gate = Completer<CarPage>();
        repository.onSearch = (query) {
          if (query.page == 0) {
            return Future.value(
              pageOf([carNumber(1), carNumber(2)], totalPages: 2, total: 4),
            );
          }
          return gate.future;
        };
        await cubit.load();

        final first = cubit.loadMore();
        await cubit.loadMore();
        expect(repository.searches.where((q) => q.page == 1), hasLength(1));

        gate.complete(
          pageOf(
            [carNumber(2), carNumber(3)],
            page: 1,
            totalPages: 2,
            total: 4,
          ),
        );
        await first;

        expect(cubit.state.cars.map((c) => c.id), [1, 2, 3]);
      },
    );

    test('a failed loadMore keeps the list and can be retried', () async {
      var failNext = false;
      repository.onSearch = (query) async {
        if (query.page == 1 && failNext) {
          failNext = false;
          throw Exception('boom');
        }
        return pageOf(
          [carNumber(query.page * 10 + 1)],
          page: query.page,
          totalPages: 2,
          total: 2,
        );
      };
      await cubit.load();
      failNext = true;

      await cubit.loadMore();

      expect(cubit.state.loadMoreFailed, isTrue);
      expect(cubit.state.loadingMore, isFalse);
      expect(cubit.state.cars.length, 1);

      await cubit.loadMore();

      expect(cubit.state.loadMoreFailed, isFalse);
      expect(cubit.state.cars.length, 2);
    });

    test('search text is debounced into one request', () async {
      await cubit.load();
      repository.searches.clear();

      cubit
        ..setQuery('c')
        ..setQuery('ci')
        ..setQuery('civic');
      expect(repository.searches, isEmpty);
      await _pastDebounce();

      expect(repository.searches, hasLength(1));
      expect(repository.searches.single.searchTerm, 'civic');
      expect(repository.searches.single.page, 0);
      expect(cubit.state.query, 'civic');
    });

    test(
      'a slow response for an old query never replaces a newer one',
      () async {
        final slow = Completer<CarPage>();
        repository.onSearch = (query) {
          if (query.sort == CarSort.recommended) return slow.future;
          return Future.value(pageOf([carNumber(99)]));
        };
        final first = cubit.load();

        await cubit.setSort(CarSort.priceAsc);
        slow.complete(pageOf([carNumber(1)]));
        await first;

        expect(cubit.state.cars.map((c) => c.id), [99]);
        expect(cubit.state.sort, CarSort.priceAsc);
        expect(cubit.state.phase, CarListPhase.ready);
      },
    );

    test('a new query drops an in-flight next page', () async {
      final gate = Completer<CarPage>();
      repository.onSearch = (query) {
        if (query.page == 1) return gate.future;
        return Future.value(
          pageOf([carNumber(query.searchTerm.isEmpty ? 1 : 7)], totalPages: 2),
        );
      };
      await cubit.load();
      final more = cubit.loadMore();

      cubit.setQuery('x');
      expect(cubit.state.loadingMore, isFalse);
      gate.complete(pageOf([carNumber(2)], page: 1, totalPages: 2));
      await more;
      await _pastDebounce();

      expect(cubit.state.cars.map((c) => c.id), [7]);
    });

    test(
      'loadMore waits while a reload or a pending search is running',
      () async {
        final gate = Completer<CarPage>();
        repository.onSearch = (query) {
          if (query.sort == CarSort.priceAsc) return gate.future;
          return Future.value(pageOf([carNumber(1)], totalPages: 2));
        };
        await cubit.load();
        repository.searches.clear();

        final reload = cubit.setSort(CarSort.priceAsc);
        await cubit.loadMore();
        expect(repository.searches, hasLength(1));
        gate.complete(pageOf([carNumber(2)], totalPages: 2));
        await reload;

        repository.searches.clear();
        cubit.setQuery('abc');
        await cubit.loadMore();
        expect(repository.searches, isEmpty);
        await _pastDebounce();
        expect(repository.searches, hasLength(1));
      },
    );

    test('CAT-02 filters and sort reload from page 0', () async {
      await cubit.load();
      repository.searches.clear();

      await cubit.applyFilters(
        const CarFilterSelection(bodyType: 'SUV', fuelType: 'Hybrid'),
      );
      await cubit.setSort(CarSort.priceDesc);

      expect(repository.searches[0].filters.bodyType, 'SUV');
      expect(repository.searches[1].sort, CarSort.priceDesc);
      expect(repository.searches[1].filters.fuelType, 'Hybrid');

      await cubit.removeFilter(CarFilterKey.bodyType);
      expect(repository.searches[2].filters.bodyType, isNull);
      expect(repository.searches[2].filters.fuelType, 'Hybrid');

      await cubit.clearFilters();
      expect(repository.searches[3].filters.isActive, isFalse);
      expect(cubit.state.filters.isActive, isFalse);
    });

    test('applying the same filters or sort does not refetch', () async {
      await cubit.load();
      repository.searches.clear();

      await cubit.applyFilters(const CarFilterSelection());
      await cubit.setSort(CarSort.recommended);

      expect(repository.searches, isEmpty);
    });

    test('refresh keeps the list while loading and on failure', () async {
      repository.onSearch = (_) async => pageOf([carNumber(1)]);
      await cubit.load();

      final phases = <CarListPhase>[];
      final subscription = cubit.stream.listen((s) => phases.add(s.phase));
      repository.onSearch = (_) async => pageOf([carNumber(1), carNumber(2)]);
      await cubit.refresh();
      expect(cubit.state.cars.length, 2);

      repository.onSearch = (_) => networkDown();
      await cubit.refresh();
      await pumpEventQueue();
      await subscription.cancel();

      expect(phases, everyElement(CarListPhase.ready));
      expect(cubit.state.cars.length, 2);
    });
  });

  group('FilterOptionsCubit', () {
    test('CAT-02 loads options from the API', () async {
      final options = FilterOptionsCubit(repository: repository);
      addTearDown(options.close);

      await options.load();

      expect(options.state.phase, FilterOptionsPhase.ready);
      expect(options.state.options.brands, isNotEmpty);
    });

    test('a failure is retried only until options are ready', () async {
      final options = FilterOptionsCubit(repository: repository);
      addTearDown(options.close);
      repository.onFilterOptions = () => networkDown();
      await options.load();
      expect(options.state.phase, FilterOptionsPhase.failure);

      repository.onFilterOptions = null;
      await options.loadIfNeeded();
      expect(options.state.phase, FilterOptionsPhase.ready);

      final requests = repository.filterOptionRequests;
      await options.loadIfNeeded();
      expect(repository.filterOptionRequests, requests);
    });
  });
}
