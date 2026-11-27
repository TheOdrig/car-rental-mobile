import 'dart:async';

import 'package:car_rental_mobile/src/dev_gallery/catalog_fixture_data.dart';
import 'package:car_rental_mobile/src/features/auth/application/session_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_repository.dart';
import 'package:car_rental_mobile/src/features/auth/domain/registration_data.dart';
import 'package:car_rental_mobile/src/features/auth/domain/user_profile.dart';
import 'package:car_rental_mobile/src/features/catalog/application/car_detail_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/application/car_list_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/application/filter_options_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_page.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_sort.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/car_detail_page.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/car_filters_sheet.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/car_list_page.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_copy.dart';
import 'package:car_rental_mobile/src/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_catalog_repository.dart';
import '../../../support/phone_harness.dart';

class _NoAuth implements AuthRepository {
  @override
  Future<UserProfile?> restore() async => null;

  @override
  Future<UserProfile> login({
    required String username,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<UserProfile> register(RegistrationData data) =>
      throw UnimplementedError();

  @override
  Future<void> forgotPassword(String email) => throw UnimplementedError();

  @override
  Future<void> logout() async {}
}

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('car list wired to cubits', () {
    late FakeCatalogRepository repository;
    late List<int> opened;

    setUp(() {
      repository = FakeCatalogRepository();
      opened = [];
    });

    Future<void> pumpList(WidgetTester tester, {double height = 844}) async {
      await pumpPhoneWidget(
        tester,
        Scaffold(
          body: MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) => CarListCubit(
                  repository: repository,
                  searchDebounce: const Duration(milliseconds: 10),
                )..load(),
              ),
              BlocProvider(
                create: (_) => FilterOptionsCubit(repository: repository),
              ),
            ],
            child: CarListPage(onOpenCar: opened.add),
          ),
        ),
        height: height,
      );
    }

    testWidgets('CAT-01 shows the loading state and then the cars', (
      tester,
    ) async {
      final gate = Completer<CarPage>();
      repository.onSearch = (_) => gate.future;
      await pumpList(tester);

      expect(find.text(CatalogCopy.listLoading), findsOneWidget);

      gate.complete(pageOf(fixtureCars, total: 24, totalPages: 2));
      await tester.pumpAndSettle();

      expect(find.text(CatalogCopy.listCount(24)), findsOneWidget);
      expect(find.text(CatalogCopy.showing(5, 24)), findsOneWidget);
      expect(find.text('Toyota Corolla'), findsOneWidget);
      expect(find.text(r'$52.00'), findsWidgets);

      await tester.tap(find.text('Toyota Corolla'));
      expect(opened, [101]);
    });

    testWidgets('shows the empty state', (tester) async {
      repository.onSearch = (_) async => pageOf(const []);
      await pumpList(tester);
      await tester.pumpAndSettle();

      expect(find.text(CatalogCopy.emptyTitle), findsOneWidget);
    });

    testWidgets('shows the error state and retries', (tester) async {
      repository.onSearch = (_) => networkDown();
      await pumpList(tester);
      await tester.pumpAndSettle();
      expect(find.text(CatalogCopy.errorTitle), findsOneWidget);

      repository.onSearch = null;
      await tester.tap(find.text(CatalogCopy.tryAgain));
      await tester.pumpAndSettle();

      expect(find.text('Toyota Corolla'), findsOneWidget);
      expect(find.text(CatalogCopy.errorTitle), findsNothing);
    });

    testWidgets('typing searches after the debounce', (tester) async {
      await pumpList(tester);
      await tester.pumpAndSettle();
      repository.searches.clear();

      await tester.enterText(find.byType(TextField), 'civic');
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(repository.searches.single.searchTerm, 'civic');
    });

    testWidgets('CAT-02 applying filters from the sheet filters the list', (
      tester,
    ) async {
      await pumpList(tester);
      await tester.pumpAndSettle();
      repository.searches.clear();

      await tester.tap(find.text(CatalogCopy.filtersButton));
      await tester.pumpAndSettle();
      expect(find.text(CatalogCopy.filtersTitle), findsWidgets);
      expect(find.text('Honda'), findsOneWidget);

      final sheet = find.byType(CarFiltersSheet);
      await tester.tap(find.descendant(of: sheet, matching: find.text('SUV')));
      await tester.pump();
      await tester.tap(
        find.descendant(of: sheet, matching: find.text('Automatic')),
      );
      await tester.pumpAndSettle();
      expect(find.text(CatalogCopy.resetAll), findsOneWidget);
      await tester.tap(find.text(CatalogCopy.applyFilters));
      await tester.pumpAndSettle();

      expect(repository.searches.single.filters.bodyType, 'SUV');
      expect(repository.searches.single.filters.transmissionType, 'Automatic');
      expect(find.text(CatalogCopy.filtersActive), findsOneWidget);
      expect(find.text(CatalogCopy.clearAll), findsOneWidget);

      await tester.tap(
        find.byTooltip(CatalogCopy.removeFilter(CarFilterKey.bodyType)),
      );
      await tester.pumpAndSettle();
      expect(repository.searches.last.filters.bodyType, isNull);
      expect(repository.searches.last.filters.transmissionType, 'Automatic');
    });

    testWidgets('the filter sheet shows loading and error states for options', (
      tester,
    ) async {
      final gate = Completer<CarFilterOptions>();
      repository.onFilterOptions = () => gate.future;
      await pumpList(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text(CatalogCopy.filtersButton));
      await tester.pump();
      expect(find.text('Honda'), findsNothing);
      expect(find.text(CatalogCopy.optionsFailed), findsNothing);

      gate.completeError(Exception('down'));
      await tester.pumpAndSettle();
      expect(find.text(CatalogCopy.optionsFailed), findsWidgets);
    });

    testWidgets('CAT-02 a failed options load is retried on the next open', (
      tester,
    ) async {
      repository.onFilterOptions = () => networkDown();
      await pumpList(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text(CatalogCopy.filtersButton));
      await tester.pumpAndSettle();
      expect(find.text(CatalogCopy.optionsFailed), findsWidgets);
      await tester.tap(find.text(CatalogCopy.applyFilters));
      await tester.pumpAndSettle();

      repository.onFilterOptions = null;
      await tester.tap(find.text(CatalogCopy.filtersButton));
      await tester.pumpAndSettle();

      expect(find.text('Honda'), findsOneWidget);
      expect(repository.filterOptionRequests, 2);
    });

    testWidgets('choosing a sort reloads with the mapped API sort', (
      tester,
    ) async {
      await pumpList(tester);
      await tester.pumpAndSettle();
      repository.searches.clear();

      await tester.tap(find.text(CatalogCopy.sortRecommended));
      await tester.pumpAndSettle();
      await tester.tap(find.text(CatalogCopy.sortPriceAsc).last);
      await tester.pumpAndSettle();

      expect(repository.searches.single.sort, CarSort.priceAsc);
      expect(find.text(CatalogCopy.sortPriceAsc), findsOneWidget);
    });

    testWidgets('CAT-07 scrolling to the end loads the next page', (
      tester,
    ) async {
      repository.onSearch = (query) async => query.page == 0
          ? pageOf(
              [for (var i = 1; i <= 12; i++) carNumber(i)],
              totalPages: 2,
              total: 14,
            )
          : pageOf(
              [carNumber(13), carNumber(14)],
              page: 1,
              totalPages: 2,
              total: 14,
            );
      await pumpList(tester);
      await tester.pumpAndSettle();
      expect(find.text(CatalogCopy.showing(12, 14)), findsOneWidget);

      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -6000),
      );
      await tester.pumpAndSettle();

      expect(repository.searches.map((q) => q.page), [0, 1]);
      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -6000),
      );
      await tester.pumpAndSettle();
      expect(find.text('Brand Model 14'), findsOneWidget);
    });

    testWidgets('a failed next page offers a retry without losing the list', (
      tester,
    ) async {
      var failing = true;
      repository.onSearch = (query) async {
        if (query.page == 1 && failing) throw Exception('boom');
        return query.page == 0
            ? pageOf(
                [for (var i = 1; i <= 12; i++) carNumber(i)],
                totalPages: 2,
                total: 13,
              )
            : pageOf([carNumber(13)], page: 1, totalPages: 2, total: 13);
      };
      await pumpList(tester);
      await tester.pumpAndSettle();

      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -6000),
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -6000),
      );
      await tester.pumpAndSettle();
      expect(find.text(CatalogCopy.tryAgain), findsOneWidget);
      expect(find.text('Brand Model 12'), findsOneWidget);

      failing = false;
      await tester.tap(find.text(CatalogCopy.tryAgain));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -6000),
      );
      await tester.pumpAndSettle();

      expect(find.text(CatalogCopy.tryAgain), findsNothing);
      expect(find.text('Brand Model 13'), findsOneWidget);
    });

    testWidgets('pull to refresh reloads the first page', (tester) async {
      await pumpList(tester);
      await tester.pumpAndSettle();
      repository.searches.clear();

      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, 400),
      );
      await tester.pumpAndSettle();

      expect(repository.searches.single.page, 0);
    });
  });

  group('car detail wired to cubits', () {
    late FakeCatalogRepository repository;
    late SessionCubit session;
    late List<String> events;

    setUp(() {
      repository = FakeCatalogRepository();
      session = SessionCubit(
        repository: _NoAuth(),
        signedOut: const Stream<void>.empty(),
      )..emit(const SessionState.signedOut());
      events = [];
    });

    tearDown(() => session.close());

    Future<void> pumpDetail(WidgetTester tester, {double height = 2400}) async {
      tester.view.physicalSize = Size(700, height);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: BlocProvider.value(
            value: session,
            child: BlocProvider(
              create: (_) => CarDetailCubit(
                repository: repository,
                carId: 101,
                clock: () => DateTime.utc(2027, 3, 10, 12),
              )..load(),
              child: CarDetailPage(
                onBack: () => events.add('back'),
                onBrowseCars: () => events.add('browse'),
                onLogin: () => events.add('login'),
                onRequestRental: (id, start, end) =>
                    events.add('request $id $start $end'),
                onOpenCar: (id) => events.add('open $id'),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    Future<void> pickRange(WidgetTester tester, String from, String to) async {
      await tester.tap(find.text(CatalogCopy.selectDate).first);
      await tester.pumpAndSettle();
      final dialog = find.byType(DateRangePickerDialog);
      await tester.tap(
        find.descendant(of: dialog, matching: find.text(from)).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: dialog, matching: find.text(to)).first,
      );
      await tester.pumpAndSettle();
    }

    testWidgets('CAT-03 CAT-04 renders the guest state from the API data', (
      tester,
    ) async {
      await pumpDetail(tester);
      await tester.pumpAndSettle();

      expect(find.text('Toyota Corolla'), findsOneWidget);
      expect(find.text(CatalogCopy.specificationsTitle), findsOneWidget);
      expect(find.text('March 2027'), findsOneWidget);
      expect(find.text(CatalogCopy.loginToBook), findsOneWidget);
      expect(find.text('Honda Civic'), findsOneWidget);

      await tester.tap(find.text(CatalogCopy.loginToBook));
      expect(events, ['login']);
    });

    testWidgets('shows the loading state first', (tester) async {
      final gate = Completer<Never>();
      repository.onCar = (_) => gate.future;
      await pumpDetail(tester);

      expect(find.text(CatalogCopy.specificationsTitle), findsNothing);
      expect(find.text('Toyota Corolla'), findsNothing);
    });

    testWidgets('shows not-found and error states with their actions', (
      tester,
    ) async {
      repository.onCar = (_) => notFound();
      await pumpDetail(tester);
      await tester.pumpAndSettle();
      expect(find.text(CatalogCopy.notFoundTitle), findsOneWidget);
      await tester.tap(find.text(CatalogCopy.browseAllCars));
      expect(events, ['browse']);
    });

    testWidgets('an error state retries the load', (tester) async {
      repository.onCar = (_) => networkDown();
      await pumpDetail(tester);
      await tester.pumpAndSettle();
      expect(find.text(CatalogCopy.detailErrorTitle), findsOneWidget);

      repository.onCar = null;
      await tester.tap(find.text(CatalogCopy.detailTryAgain));
      await tester.pumpAndSettle();

      expect(find.text('Toyota Corolla'), findsOneWidget);
    });

    testWidgets('CAT-05 picking dates shows the price preview for a guest', (
      tester,
    ) async {
      await pumpDetail(tester);
      await tester.pumpAndSettle();

      await pickRange(tester, '12', '15');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Mar 12, 2027'), findsWidgets);
      expect(find.text('Mar 15, 2027'), findsWidgets);
      expect(repository.priceRequests.single, (
        DateTime(2027, 3, 12),
        DateTime(2027, 3, 15),
      ));
      expect(find.text(CatalogCopy.rentalLine(4)), findsOneWidget);
      expect(find.text(r'$196.56'), findsOneWidget);
      expect(find.text(CatalogCopy.chargedIn('USD')), findsOneWidget);
      expect(find.text(CatalogCopy.loginToBook), findsOneWidget);
    });

    testWidgets('reopening the picker with a chosen range does not assert', (
      tester,
    ) async {
      await pumpDetail(tester);
      await tester.pumpAndSettle();
      await pickRange(tester, '12', '15');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mar 12, 2027').first);
      await tester.pumpAndSettle();

      expect(find.byType(DateRangePickerDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('CAT-04 booked days cannot end a range', (tester) async {
      await pumpDetail(tester);
      await tester.pumpAndSettle();

      await pickRange(tester, '12', '20');

      expect(find.byType(DateRangePickerDialog), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(DateRangePickerDialog), findsOneWidget);
      expect(repository.priceRequests, isEmpty);
    });

    testWidgets('the price-failed state falls back to the daily rate', (
      tester,
    ) async {
      repository.onPrice = (_, _, _) => networkDown();
      await pumpDetail(tester);
      await tester.pumpAndSettle();

      await pickRange(tester, '12', '15');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text(r'$208.00'), findsWidgets);
      expect(find.text(CatalogCopy.chargedInFallback('USD')), findsOneWidget);
    });

    testWidgets('the price-loading state shows while the preview is pending', (
      tester,
    ) async {
      final gate = Completer<Never>();
      repository.onPrice = (_, _, _) => gate.future;
      await pumpDetail(tester);
      await tester.pumpAndSettle();

      await pickRange(tester, '12', '15');
      await tester.tap(find.text('Save'));
      await tester.pump();
      await tester.pump();

      expect(find.text(CatalogCopy.estimatedTotal), findsNothing);
      expect(find.text(CatalogCopy.rentalLine(4)), findsNothing);
    });

    testWidgets('a car that is not bookable shows the status message', (
      tester,
    ) async {
      repository
        ..onCar = ((_) async => fixtureCarDetailMaintenance)
        ..onCalendar = ((_, month) async =>
            monthCalendar(month, blocked: true));
      await pumpDetail(tester);
      await tester.pumpAndSettle();

      expect(
        find.text(
          CatalogCopy.statusMessage(fixtureCarDetailMaintenance.status),
        ),
        findsWidgets,
      );
      expect(find.text(CatalogCopy.startDate), findsNothing);
    });

    testWidgets('signed in shows Request Rental and passes the range on', (
      tester,
    ) async {
      session.signIn(const UserProfile(username: 'jane'));
      await pumpDetail(tester);
      await tester.pumpAndSettle();
      await pickRange(tester, '12', '15');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      await _reveal(tester, find.text(CatalogCopy.requestRental));
      await tester.tap(find.text(CatalogCopy.requestRental));

      expect(events, [
        'request 101 2027-03-12 00:00:00.000 2027-03-15 00:00:00.000',
      ]);
    });

    testWidgets('signed in without dates shows the required errors', (
      tester,
    ) async {
      session.signIn(const UserProfile(username: 'jane'));
      await pumpDetail(tester);
      await tester.pumpAndSettle();

      await _reveal(tester, find.text(CatalogCopy.requestRental));
      await tester.tap(find.text(CatalogCopy.requestRental));
      await tester.pumpAndSettle();

      expect(find.text(CatalogCopy.startDateRequired), findsOneWidget);
      expect(find.text(CatalogCopy.endDateRequired), findsOneWidget);
      expect(events, isEmpty);
    });

    testWidgets('a failed calendar month shows the retry in the section', (
      tester,
    ) async {
      var down = true;
      repository.onCalendar = (_, month) async {
        if (down && month == '2027-03') throw Exception('down');
        return monthCalendar(month);
      };
      await pumpDetail(tester);
      await tester.pumpAndSettle();

      expect(find.text(CatalogCopy.availabilityTitle), findsOneWidget);
      expect(find.text(CatalogCopy.calendarEmpty), findsOneWidget);

      down = false;
      await tester.tap(
        find.descendant(
          of: find.byType(CarDetailPage),
          matching: find.text(CatalogCopy.tryAgain),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('March 2027'), findsOneWidget);
      expect(find.text(CatalogCopy.calendarEmpty), findsNothing);
    });

    testWidgets('month navigation loads the next month', (tester) async {
      await pumpDetail(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(CatalogCopy.nextMonth));
      await tester.pumpAndSettle();

      expect(find.text('April 2027'), findsOneWidget);
    });
  });
}
