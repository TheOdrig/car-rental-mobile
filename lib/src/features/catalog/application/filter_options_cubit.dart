import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/catalog_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum FilterOptionsPhase { loading, ready, failure }

final class FilterOptionsState {
  const FilterOptionsState({
    this.phase = FilterOptionsPhase.loading,
    this.options = const CarFilterOptions(),
  });

  final FilterOptionsPhase phase;
  final CarFilterOptions options;
}

class FilterOptionsCubit extends Cubit<FilterOptionsState> {
  FilterOptionsCubit({required this._repository})
    : super(const FilterOptionsState());

  final CatalogRepository _repository;
  bool _loading = false;

  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    emit(const FilterOptionsState());
    try {
      final options = await _repository.filterOptions();
      if (isClosed) return;
      emit(
        FilterOptionsState(phase: FilterOptionsPhase.ready, options: options),
      );
    } on Object {
      if (isClosed) return;
      emit(const FilterOptionsState(phase: FilterOptionsPhase.failure));
    } finally {
      _loading = false;
    }
  }

  Future<void> loadIfNeeded() {
    if (state.phase == FilterOptionsPhase.ready) return Future.value();
    return load();
  }
}
