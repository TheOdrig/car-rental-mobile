import 'package:car_rental_mobile/src/dev_gallery/cases/car-filters/fixtures.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/car_filters_sheet.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_copy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/phone_harness.dart';

void main() {
  defineStateRenderTests(carFiltersScreen, {
    'default': [
      CatalogCopy.filtersTitle,
      CatalogCopy.bodyTypeSection,
      'SUV',
      CatalogCopy.applyFilters,
    ],
    'with-selections': [CatalogCopy.resetAll, 'Hybrid'],
    'options-loading': [CatalogCopy.brandSection],
    'options-error': [CatalogCopy.optionsFailed],
  });

  group('stress', () {
    for (final scale in const [1.0, 1.5]) {
      for (final dark in const [false, true]) {
        testWidgets('thirty long options scale $scale dark $dark', (
          tester,
        ) async {
          final long = [
            for (var i = 0; i < 30; i++)
              'Brand number $i with a very long descriptive name',
          ];
          await pumpPhoneWidget(
            tester,
            Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 700),
                  child: CarFiltersSheet(
                    state: CarFiltersViewState(
                      options: CarFilterOptions(
                        brands: long,
                        bodyTypes: long,
                        fuelTypes: long,
                      ),
                      selection: CarFilterSelection(brand: long.first),
                    ),
                    onSelectionChanged: (_) {},
                    onReset: () {},
                    onApply: () {},
                  ),
                ),
              ),
            ),
            textScale: scale,
            dark: dark,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  testWidgets('a section without options says so', (tester) async {
    await pumpPhoneWidget(
      tester,
      Scaffold(
        body: CarFiltersSheet(
          state: const CarFiltersViewState(
            options: CarFilterOptions(bodyTypes: ['SUV']),
          ),
          onSelectionChanged: (_) {},
          onReset: () {},
          onApply: () {},
        ),
      ),
    );
    expect(find.text(CatalogCopy.optionsEmpty), findsNWidgets(3));
  });

  testWidgets('tapping an option toggles it in the selection', (tester) async {
    final changes = <CarFilterSelection>[];
    await pumpPhoneWidget(
      tester,
      Scaffold(
        body: CarFiltersSheet(
          state: const CarFiltersViewState(
            options: CarFilterOptions(bodyTypes: ['SUV', 'Sedan']),
            selection: CarFilterSelection(bodyType: 'SUV'),
          ),
          onSelectionChanged: changes.add,
          onReset: () {},
          onApply: () {},
        ),
      ),
    );
    await tester.tap(find.text('SUV'));
    await tester.tap(find.text('Sedan'));
    expect(changes.first.bodyType, isNull);
    expect(changes.last.bodyType, 'Sedan');
  });
}
