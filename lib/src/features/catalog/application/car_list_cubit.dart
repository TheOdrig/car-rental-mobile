import 'dart:async';

import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_page.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_search_query.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_sort.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_summary.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/catalog_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum CarListPhase { loading, ready, failure }

final class CarListState {
  const CarListState({
    this.phase = CarListPhase.loading,
    this.cars = const [],
    this.total = 0,
    this.nextPage = 0,
    this.hasMore = false,
    this.loadingMore = false,
    this.loadMoreFailed = false,
    this.query = '',
    this.filters = const CarFilterSelection(),
    this.sort = CarSort.recommended,
  });

  final CarListPhase phase;
  final List<CarSummary> cars;
  final int total;
  final int nextPage;
  final bool hasMore;
  final bool loadingMore;
  final bool loadMoreFailed;
  final String query;
  final CarFilterSelection filters;
  final CarSort sort;

  CarListState copyWith({
    CarListPhase? phase,
    List<CarSummary>? cars,
    int? total,
    int? nextPage,
    bool? hasMore,
    bool? loadingMore,
    bool? loadMoreFailed,
    String? query,
    CarFilterSelection? filters,
    CarSort? sort,
  }) {
    return CarListState(
      phase: phase ?? this.phase,
      cars: cars ?? this.cars,
      total: total ?? this.total,
      nextPage: nextPage ?? this.nextPage,
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
      query: query ?? this.query,
      filters: filters ?? this.filters,
      sort: sort ?? this.sort,
    );
  }
}

class CarListCubit extends Cubit<CarListState> {
  CarListCubit({
    required this._repository,
    this.searchDebounce = const Duration(milliseconds: 350),
  }) : super(const CarListState());

  final CatalogRepository _repository;
  final Duration searchDebounce;
  Timer? _debounce;
  int _generation = 0;
  int _reloadsInFlight = 0;

  Future<void> load() => _reload();

  Future<void> refresh() => _reload(silent: true);

  void setQuery(String text) {
    if (text == state.query) return;
    _generation++;
    emit(
      state.copyWith(query: text, loadingMore: false, loadMoreFailed: false),
    );
    _debounce?.cancel();
    _debounce = Timer(searchDebounce, () => unawaited(_reload()));
  }

  Future<void> setSort(CarSort sort) {
    if (sort == state.sort) return Future.value();
    emit(state.copyWith(sort: sort));
    return _reloadNow();
  }

  Future<void> applyFilters(CarFilterSelection filters) {
    if (filters == state.filters) return Future.value();
    emit(state.copyWith(filters: filters));
    return _reloadNow();
  }

  Future<void> removeFilter(CarFilterKey key) {
    return applyFilters(state.filters.withValue(key, null));
  }

  Future<void> clearFilters() => applyFilters(const CarFilterSelection());

  Future<void> loadMore() async {
    if (state.phase != CarListPhase.ready ||
        !state.hasMore ||
        state.loadingMore ||
        _reloadsInFlight > 0 ||
        (_debounce?.isActive ?? false)) {
      return;
    }
    final generation = _generation;
    emit(state.copyWith(loadingMore: true, loadMoreFailed: false));
    try {
      final page = await _repository.searchCars(_query(state.nextPage));
      if (isClosed || generation != _generation) return;
      emit(
        state.copyWith(
          cars: _merge(state.cars, page.cars),
          total: page.totalElements,
          nextPage: page.page + 1,
          hasMore: page.hasMore,
          loadingMore: false,
        ),
      );
    } on Object {
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(loadingMore: false, loadMoreFailed: true));
    }
  }

  Future<void> _reloadNow() {
    _debounce?.cancel();
    return _reload();
  }

  Future<void> _reload({bool silent = false}) async {
    final generation = ++_generation;
    _reloadsInFlight++;
    if (!silent) {
      emit(
        state.copyWith(
          phase: CarListPhase.loading,
          loadingMore: false,
          loadMoreFailed: false,
        ),
      );
    }
    try {
      final page = await _repository.searchCars(_query(0));
      if (isClosed || generation != _generation) return;
      emit(_ready(page));
    } on Object {
      if (isClosed || generation != _generation) return;
      if (!silent) emit(state.copyWith(phase: CarListPhase.failure));
    } finally {
      _reloadsInFlight--;
    }
  }

  CarListState _ready(CarPage page) {
    return state.copyWith(
      phase: CarListPhase.ready,
      cars: page.cars,
      total: page.totalElements,
      nextPage: page.page + 1,
      hasMore: page.hasMore,
      loadingMore: false,
      loadMoreFailed: false,
    );
  }

  CarSearchQuery _query(int page) {
    return CarSearchQuery(
      searchTerm: state.query,
      filters: state.filters,
      sort: state.sort,
      page: page,
    );
  }

  List<CarSummary> _merge(List<CarSummary> current, List<CarSummary> more) {
    final seen = {for (final car in current) car.id};
    return [
      ...current,
      for (final car in more)
        if (seen.add(car.id)) car,
    ];
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
