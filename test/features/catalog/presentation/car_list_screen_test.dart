import 'package:car_rental_mobile/src/app/main_shell.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/car-list/fixtures.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/auth_copy.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_sort.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_summary.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/car_list_screen.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_copy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/phone_harness.dart';

const _longName = CarSummary(
  id: 1,
  brand: 'Mercedes-Benz-AMG-Performance-Edition',
  model:
      'GT63SE-Performance-4MATIC-Plus-Shooting-Brake-Limited-Anniversary '
      'Edition with a very long trim description',
  productionYear: 2024,
  price: 1234567.89,
  currency: 'TRY',
  fuelType: 'Plug-in hybrid electric',
  transmissionType: 'Automatic dual clutch',
  seats: 5,
);

const _unknownCurrency = CarSummary(
  id: 2,
  brand: 'Aa',
  model: 'B',
  productionYear: 1999,
  price: 0.5,
  currency: 'CHF',
);

CarListScreen _screen(
  CarListViewState state, {
  ValueChanged<CarFilterKey>? onRemove,
  VoidCallback? onClear,
  ValueChanged<CarSort>? onSort,
  ValueChanged<int>? onOpen,
}) {
  return CarListScreen(
    state: state,
    onQueryChanged: (_) {},
    onOpenFilters: () {},
    onRemoveFilter: onRemove ?? (_) {},
    onClearFilters: onClear ?? () {},
    onSortChanged: onSort ?? (_) {},
    onRetry: () {},
    onOpenCar: onOpen ?? (_) {},
  );
}

void main() {
  defineStateRenderTests(carListScreen, {
    'default': [
      CatalogCopy.listTitle,
      CatalogCopy.listCount(24),
      CatalogCopy.showing(5, 24),
      'Toyota Corolla',
      r'$52.00',
      ShellCopy.carsTab,
    ],
    'loading': [CatalogCopy.listLoading],
    'empty': [CatalogCopy.emptyTitle, CatalogCopy.emptyDescription],
    'error': [CatalogCopy.errorTitle, CatalogCopy.tryAgain],
    'filters-applied': [
      CatalogCopy.filtersActive,
      CatalogCopy.clearAll,
      CatalogCopy.listCount(6),
    ],
    'rentals-guest': [ShellCopy.rentalsTab, AuthCopy.loginButton],
    'account-guest': [ShellCopy.accountTab, AuthCopy.createAccountLink],
  });

  group('stress, every card is laid out', () {
    for (final scale in const [1.0, 1.5]) {
      for (final dark in const [false, true]) {
        testWidgets('long names and prices scale $scale dark $dark', (
          tester,
        ) async {
          await pumpPhoneWidget(
            tester,
            Scaffold(
              body: _screen(
                const CarListViewState(
                  cars: [_longName, _unknownCurrency, _longName],
                  total: 1234567,
                  query: 'a very long search query that goes on and on',
                  filters: CarFilterSelection(
                    brand: 'Mercedes-Benz-AMG-Performance-Edition',
                    bodyType: 'Shooting brake station wagon',
                    transmissionType: 'Automatic dual clutch',
                    fuelType: 'Plug-in hybrid electric',
                  ),
                  sort: CarSort.priceDesc,
                ),
              ),
            ),
            textScale: scale,
            dark: dark,
            height: 6000,
          );
          expect(tester.takeException(), isNull);
          expect(find.text('CHF 0.50'), findsOneWidget);
        });
      }
    }

    testWidgets('skeletons at 1.5 scale in a tall viewport', (tester) async {
      await pumpPhoneWidget(
        tester,
        Scaffold(
          body: _screen(const CarListViewState(status: CarListStatus.loading)),
        ),
        textScale: 1.5,
        height: 3000,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('callbacks', () {
    testWidgets('filter chip removal and clear all report their keys', (
      tester,
    ) async {
      final removed = <CarFilterKey>[];
      var cleared = 0;
      await pumpPhoneWidget(
        tester,
        Scaffold(
          body: _screen(
            const CarListViewState(
              filters: CarFilterSelection(bodyType: 'SUV', fuelType: 'Hybrid'),
            ),
            onRemove: removed.add,
            onClear: () => cleared++,
          ),
        ),
      );
      await tester.tap(
        find.byTooltip(CatalogCopy.removeFilter(CarFilterKey.fuelType)),
      );
      await tester.tap(find.text(CatalogCopy.clearAll));
      expect(removed, [CarFilterKey.fuelType]);
      expect(cleared, 1);
    });

    testWidgets('a card reports its id and sort reports the choice', (
      tester,
    ) async {
      final opened = <int>[];
      final sorts = <CarSort>[];
      await pumpPhoneWidget(
        tester,
        Scaffold(
          body: _screen(
            const CarListViewState(cars: [_unknownCurrency], total: 1),
            onSort: sorts.add,
            onOpen: opened.add,
          ),
        ),
      );
      await tester.tap(find.text('Aa B'));
      expect(opened, [2]);
      await tester.tap(find.byTooltip(CatalogCopy.sortCars));
      await tester.pumpAndSettle();
      await tester.tap(find.text(CatalogCopy.sortNameAsc).last);
      expect(sorts, [CarSort.nameAsc]);
    });

    testWidgets('bottom navigation switches to the guest prompt', (
      tester,
    ) async {
      await pumpPhoneWidget(tester, carListShell(const CarListViewState()));
      await tester.tap(find.text(ShellCopy.accountTab));
      await tester.pump();
      expect(find.text(AuthCopy.loginButton), findsOneWidget);
    });
  });
}
