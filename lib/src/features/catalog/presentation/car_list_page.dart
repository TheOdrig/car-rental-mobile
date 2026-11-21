import 'dart:async';

import 'package:car_rental_mobile/src/features/catalog/application/car_list_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/application/filter_options_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/car_filters_host.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/car_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CarListPage extends StatelessWidget {
  const CarListPage({required this.onOpenCar, super.key});

  final ValueChanged<int> onOpenCar;

  void _openFilters(BuildContext context) {
    final list = context.read<CarListCubit>();
    final options = context.read<FilterOptionsCubit>();
    unawaited(options.loadIfNeeded());
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        builder: (sheetContext) => MultiBlocProvider(
          providers: [
            BlocProvider<CarListCubit>.value(value: list),
            BlocProvider<FilterOptionsCubit>.value(value: options),
          ],
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.85,
              ),
              child: const CarFiltersHost(),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CarListCubit>();
    return BlocBuilder<CarListCubit, CarListState>(
      builder: (context, state) {
        return CarListScreen(
          state: CarListViewState(
            status: switch (state.phase) {
              CarListPhase.loading => CarListStatus.loading,
              CarListPhase.ready => CarListStatus.ready,
              CarListPhase.failure => CarListStatus.failure,
            },
            cars: state.cars,
            total: state.total,
            query: state.query,
            filters: state.filters,
            sort: state.sort,
            loadingMore: state.loadingMore,
            loadMoreFailed: state.loadMoreFailed,
          ),
          onQueryChanged: cubit.setQuery,
          onOpenFilters: () => _openFilters(context),
          onRemoveFilter: (key) => unawaited(cubit.removeFilter(key)),
          onClearFilters: () => unawaited(cubit.clearFilters()),
          onSortChanged: (sort) => unawaited(cubit.setSort(sort)),
          onRetry: () => unawaited(cubit.load()),
          onOpenCar: onOpenCar,
          onLoadMore: () => unawaited(cubit.loadMore()),
          onRefresh: cubit.refresh,
        );
      },
    );
  }
}
