import 'dart:async';

import 'package:car_rental_mobile/src/features/catalog/application/car_list_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/application/filter_options_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/car_filters_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CarFiltersHost extends StatefulWidget {
  const CarFiltersHost({super.key});

  @override
  State<CarFiltersHost> createState() => _CarFiltersHostState();
}

class _CarFiltersHostState extends State<CarFiltersHost> {
  late CarFilterSelection _draft = context.read<CarListCubit>().state.filters;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FilterOptionsCubit, FilterOptionsState>(
      builder: (context, options) {
        return CarFiltersSheet(
          state: CarFiltersViewState(
            optionsStatus: switch (options.phase) {
              FilterOptionsPhase.loading => FilterOptionsStatus.loading,
              FilterOptionsPhase.ready => FilterOptionsStatus.ready,
              FilterOptionsPhase.failure => FilterOptionsStatus.failure,
            },
            options: options.options,
            selection: _draft,
          ),
          onSelectionChanged: (selection) => setState(() => _draft = selection),
          onReset: () => setState(() => _draft = const CarFilterSelection()),
          onApply: () {
            unawaited(context.read<CarListCubit>().applyFilters(_draft));
            Navigator.of(context).pop();
          },
        );
      },
    );
  }
}
