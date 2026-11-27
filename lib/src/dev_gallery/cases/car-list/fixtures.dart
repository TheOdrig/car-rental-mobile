import 'package:car_rental_mobile/src/app/main_shell.dart';
import 'package:car_rental_mobile/src/dev_gallery/catalog_fixture_data.dart';
import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_sort.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/car_list_screen.dart';
import 'package:flutter/widgets.dart';

void _noop() {}

void _noopQuery(String query) {}

void _noopKey(CarFilterKey key) {}

void _noopSort(CarSort sort) {}

void _noopId(int id) {}

Widget carListBody(CarListViewState state) {
  return CarListScreen(
    state: state,
    onQueryChanged: _noopQuery,
    onOpenFilters: _noop,
    onRemoveFilter: _noopKey,
    onClearFilters: _noop,
    onSortChanged: _noopSort,
    onRetry: _noop,
    onOpenCar: _noopId,
  );
}

class _CarsShellDemo extends StatefulWidget {
  const _CarsShellDemo({required this.state, this.initialTab = MainTab.cars});

  final CarListViewState state;
  final MainTab initialTab;

  @override
  State<_CarsShellDemo> createState() => _CarsShellDemoState();
}

class _CarsShellDemoState extends State<_CarsShellDemo> {
  late MainTab _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    return MainShell(
      currentTab: _tab,
      onSelectTab: (tab) => setState(() => _tab = tab),
      body: switch (_tab) {
        MainTab.cars => carListBody(widget.state),
        MainTab.rentals => GuestSignInPrompt(
          title: ShellCopy.rentalsTab,
          onLogin: _noop,
          onCreateAccount: _noop,
        ),
        MainTab.account => GuestSignInPrompt(
          title: ShellCopy.accountTab,
          onLogin: _noop,
          onCreateAccount: _noop,
        ),
      },
    );
  }
}

Widget carListShell(CarListViewState state, {MainTab tab = MainTab.cars}) {
  return _CarsShellDemo(state: state, initialTab: tab);
}

const _defaultState = CarListViewState(cars: fixtureCars, total: 24);

const _filteredState = CarListViewState(
  cars: fixtureFilteredCars,
  total: 6,
  filters: CarFilterSelection(bodyType: 'SUV', transmissionType: 'Automatic'),
);

final carListScreen = GalleryScreen(
  id: 'car-list',
  title: 'Car list',
  area: 'Catalog',
  states: [
    GalleryState(
      id: 'default',
      label: 'Default',
      api:
          'GET /api/v1/cars/search with carStatusType=AVAILABLE, sortBy, '
          'sortDirection, page, size (public, no sign-in). Response: '
          'PageResponsePublicCarResponse. Tabs are interactive: Rentals and '
          'Account show the guest prompt.',
      builder: (_) => carListShell(_defaultState),
    ),
    GalleryState(
      id: 'loading',
      label: 'Loading',
      api: 'Request in flight; skeleton cards',
      builder: (_) =>
          carListShell(const CarListViewState(status: CarListStatus.loading)),
    ),
    GalleryState(
      id: 'empty',
      label: 'Empty result',
      api: '200 with content [] and totalElements 0',
      builder: (_) =>
          carListShell(const CarListViewState(query: 'Lamborghini')),
    ),
    GalleryState(
      id: 'error',
      label: 'Error',
      api: 'No response, timeout or 5xx application/problem+json',
      builder: (_) =>
          carListShell(const CarListViewState(status: CarListStatus.failure)),
    ),
    GalleryState(
      id: 'filters-applied',
      label: 'Filters applied',
      api:
          'GET /api/v1/cars/search with bodyType=SUV and '
          'transmissionType=Automatic',
      builder: (_) => carListShell(_filteredState),
    ),
    GalleryState(
      id: 'rentals-guest',
      label: 'Rentals tab, guest',
      api:
          'No request. Guest prompt only; the Rentals content has its own screens '
          'and is not part of this state',
      builder: (_) => carListShell(_defaultState, tab: MainTab.rentals),
    ),
    GalleryState(
      id: 'account-guest',
      label: 'Account tab, guest',
      api:
          'No request. Guest prompt only; the Account content has its own screens '
          'and is not part of this state',
      builder: (_) => carListShell(_defaultState, tab: MainTab.account),
    ),
  ],
  groups: const [
    ElementGroup(
      name:
          'Heading "Browse Cars", loading line, count line "N cars '
          'available for rent", "Showing X of Y cars"',
      provenance: Provenance.verified,
      source: 'car-rental-web src/app/cars/cars-listing-content.tsx',
    ),
    ElementGroup(
      name:
          'Filters button, Active badge, Clear all, active chip labels '
          '(Brand, Type, Fuel, Transmission), "Remove ... filter" labels',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/app/cars/cars-listing-content.tsx; '
          'src/widgets/car-filters/ui/filter-chips.tsx',
    ),
    ElementGroup(
      name: 'Sort control "Sort cars" and its four options',
      provenance: Provenance.verified,
      source: 'car-rental-web src/widgets/car-filters/ui/sort-dropdown.tsx',
    ),
    ElementGroup(
      name:
          'Car card content: name, year, fuel, transmission, seats, '
          'price and "/day", image alt text',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/entities/car/ui/car-card.tsx; API '
          'PublicCarResponse (brand, model, productionYear, price, '
          'currencyType, fuelType, transmissionType, seats, imageUrl, '
          'thumbnailUrl)',
    ),
    ElementGroup(
      name: 'Empty state "No cars found" and its description',
      provenance: Provenance.verified,
      source: 'car-rental-web src/entities/car/ui/car-grid.tsx CarGridEmpty',
    ),
    ElementGroup(
      name: 'Error state "Failed to load cars", description, "Try Again"',
      provenance: Provenance.verified,
      source: 'car-rental-web src/app/cars/cars-listing-content.tsx',
    ),
    ElementGroup(
      name: 'Prices in the currency the API returns, no conversion note',
      provenance: Provenance.verified,
      source: 'the web converts prices; the app shows the API currency',
    ),
    ElementGroup(
      name:
          'Bottom navigation: Cars, Rentals, Account; open without sign-in; '
          'guest prompt on Rentals and Account (heading is the tab name, '
          'body and buttons reuse the login copy)',
      provenance: Provenance.verified,
      source:
          'copy from AuthCopy loginSubtitle, loginButton and '
          'createAccountLink',
    ),
    ElementGroup(
      name: 'Search field',
      provenance: Provenance.verified,
      source:
          'searchTerm on /cars/search; the hint text '
          '"Search cars" is PROPOSED microcopy',
    ),
    ElementGroup(
      name:
          'Layout: single-column cards, search field and filter button '
          'order, tab icons, placeholder image area',
      provenance: Provenance.proposed,
      source: 'Presentation detail with no web equivalent',
    ),
  ],
  notRendered: const [
    'Date-based availability search, Total and discount badge on cards (not built)',
    'Numbered pagination; the list shows the count text only',
    'Price range filter',
    'Grid and list view toggle, breadcrumb, raw API error text box (web '
        'only)',
    'Home hero, featured carousel and promotional banners (the app opens '
        'on the car list)',
    'Converted-price notes',
  ],
);
