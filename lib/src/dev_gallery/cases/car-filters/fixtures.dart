import 'package:car_rental_mobile/src/dev_gallery/cases/car-list/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/catalog_fixture_data.dart';
import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/car_filters_sheet.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/car_list_screen.dart';
import 'package:flutter/material.dart';

void _noop() {}

void _noopSelection(CarFilterSelection selection) {}

class _SheetOverList extends StatelessWidget {
  const _SheetOverList({required this.state});

  final CarFiltersViewState state;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Scaffold(
            body: SafeArea(
              child: carListBody(
                const CarListViewState(cars: fixtureCars, total: 24),
              ),
            ),
          ),
        ),
        const Positioned.fill(child: ColoredBox(color: Color(0x8A000000))),
        Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.85,
            ),
            child: CarFiltersSheet(
              state: state,
              onSelectionChanged: _noopSelection,
              onReset: _noop,
              onApply: _noop,
            ),
          ),
        ),
      ],
    );
  }
}

const _defaultState = CarFiltersViewState(options: fixtureFilterOptions);

const _selectedState = CarFiltersViewState(
  options: fixtureFilterOptions,
  selection: CarFilterSelection(
    bodyType: 'SUV',
    transmissionType: 'Automatic',
    fuelType: 'Hybrid',
  ),
);

final carFiltersScreen = GalleryScreen(
  id: 'car-filters',
  title: 'Car filters',
  area: 'Catalog',
  states: [
    GalleryState(
      id: 'default',
      label: 'Default',
      api:
          'GET /api/v1/cars/filter-options returns FilterOptionsResponse '
          '{brands, bodyTypes, transmissionTypes, fuelTypes}, all string '
          'arrays (public)',
      builder: (_) => const _SheetOverList(state: _defaultState),
    ),
    GalleryState(
      id: 'with-selections',
      label: 'With selections',
      api:
          'Same options; the selection maps to bodyType, transmissionType '
          'and fuelType on GET /api/v1/cars/search',
      builder: (_) => const _SheetOverList(state: _selectedState),
    ),
    GalleryState(
      id: 'options-loading',
      label: 'Options loading',
      api: 'filter-options request in flight',
      builder: (_) => const _SheetOverList(
        state: CarFiltersViewState(optionsStatus: FilterOptionsStatus.loading),
      ),
    ),
    GalleryState(
      id: 'options-error',
      label: 'Options error',
      api: 'filter-options failed (network or 5xx)',
      builder: (_) => const _SheetOverList(
        state: CarFiltersViewState(optionsStatus: FilterOptionsStatus.failure),
      ),
    ),
  ],
  groups: const [
    ElementGroup(
      name: 'Sheet title "Filters", "Reset All", "Apply Filters"',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/widgets/car-filters/ui/filter-sidebar.tsx; '
          'src/app/cars/cars-listing-content.tsx',
    ),
    ElementGroup(
      name:
          'Sections Body Type, Transmission, Fuel Type with API option '
          'values as labels, one value per group',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/widgets/car-filters/ui/filter-sidebar.tsx; '
          'options come from the filter-options endpoint',
    ),
    ElementGroup(
      name: 'Section "Brand" from the brands option list',
      provenance: Provenance.verified,
      source:
          'API FilterOptionsResponse.brands; label from '
          'car-rental-web src/widgets/car-filters/ui/filter-panel.tsx (the '
          'web sidebar itself does not render brand)',
    ),
    ElementGroup(
      name:
          '"Filter options could not be loaded." and "No options '
          'available."',
      provenance: Provenance.verified,
      source: 'car-rental-web src/widgets/car-filters/ui/filter-sidebar.tsx',
    ),
    ElementGroup(
      name:
          'Bottom sheet over the list, chips for options, pinned Apply '
          'button, section order',
      provenance: Provenance.proposed,
      source: 'Presentation detail with no web equivalent',
    ),
  ],
  notRendered: const [
    'Price range per day slider',
    'Seats and production year filters (web store only, no UI)',
  ],
);
