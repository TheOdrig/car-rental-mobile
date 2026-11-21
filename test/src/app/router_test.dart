import 'dart:async';

import 'package:car_rental_mobile/src/app/app_config.dart';
import 'package:car_rental_mobile/src/app/car_rental_app.dart';
import 'package:car_rental_mobile/src/app/composition.dart';
import 'package:car_rental_mobile/src/app/main_shell.dart';
import 'package:car_rental_mobile/src/app/router.dart';
import 'package:car_rental_mobile/src/dev_gallery/rental_fixture_data.dart';
import 'package:car_rental_mobile/src/features/auth/application/forgot_password_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/application/login_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/application/register_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/application/session_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_failure.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_repository.dart';
import 'package:car_rental_mobile/src/features/auth/domain/registration_data.dart';
import 'package:car_rental_mobile/src/features/auth/domain/user_profile.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/auth_copy.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/login_screen.dart';
import 'package:car_rental_mobile/src/features/catalog/application/car_detail_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/application/car_list_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/application/filter_options_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/catalog_repository.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_copy.dart';
import 'package:car_rental_mobile/src/features/payments/application/pay_rental_cubit.dart';
import 'package:car_rental_mobile/src/features/payments/presentation/payments_copy.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_detail_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_list_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_request_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rentals_changes.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_repository.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rentals_copy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/fake_catalog_repository.dart';
import '../../support/fake_payment_repository.dart';
import '../../support/fake_payment_sheet_gateway.dart';
import '../../support/fake_rental_repository.dart';

class _FakeRepository implements AuthRepository {
  _FakeRepository({this.restored});

  UserProfile? restored;
  Completer<UserProfile?>? restoreGate;
  int logouts = 0;

  @override
  Future<UserProfile?> restore() {
    final gate = restoreGate;
    return gate == null ? Future.value(restored) : gate.future;
  }

  @override
  Future<UserProfile> login({
    required String username,
    required String password,
  }) async {
    if (password == 'wrong-pass') throw const InvalidCredentialsFailure();
    return UserProfile(username: username);
  }

  @override
  Future<UserProfile> register(RegistrationData data) async =>
      UserProfile(username: data.username);

  @override
  Future<void> forgotPassword(String email) async {}

  @override
  Future<void> logout() async => logouts++;
}

void _registerFactories(
  _FakeRepository repository,
  SessionCubit session,
  CatalogRepository catalog,
  RentalRepository rentals,
  FakePaymentRepository payments,
  FakePaymentSheetGateway gateway,
) {
  sl
    ..registerSingleton<CatalogRepository>(catalog)
    ..registerFactory<LoginCubit>(
      () => LoginCubit(repository: repository, session: session),
    )
    ..registerFactory<RegisterCubit>(
      () => RegisterCubit(repository: repository, session: session),
    )
    ..registerFactory<ForgotPasswordCubit>(
      () => ForgotPasswordCubit(repository: repository),
    )
    ..registerFactory<CarListCubit>(() => CarListCubit(repository: catalog))
    ..registerFactory<FilterOptionsCubit>(
      () => FilterOptionsCubit(repository: catalog),
    )
    ..registerFactoryParam<CarDetailCubit, int, void>(
      (id, _) => CarDetailCubit(
        repository: catalog,
        carId: id,
        clock: () => DateTime.utc(2027, 3, 10, 12),
      ),
    )
    ..registerSingleton<AppConfig>(
      AppConfig(apiBaseUri: Uri.parse('http://api.test')),
    )
    ..registerSingleton<RentalsChanges>(RentalsChanges())
    ..registerFactory<RentalListCubit>(
      () => RentalListCubit(
        repository: rentals,
        changes: sl<RentalsChanges>(),
        clock: () => DateTime.utc(2027, 3, 10, 12),
      ),
    )
    ..registerFactoryParam<RentalDetailCubit, int, void>(
      (id, _) => RentalDetailCubit(
        repository: rentals,
        payments: payments,
        changes: sl<RentalsChanges>(),
        rentalId: id,
        clock: () => DateTime.utc(2027, 3, 10, 12),
      ),
    )
    ..registerFactoryParam<PayRentalCubit, int, void>(
      (id, _) => PayRentalCubit(
        payments: payments,
        rentals: rentals,
        gateway: gateway,
        changes: sl<RentalsChanges>(),
        rentalId: id,
        clock: () => DateTime.utc(2027, 3, 10, 12),
      ),
    )
    ..registerFactoryParam<RentalRequestCubit, RentalRequestArgs, void>(
      (args, _) => RentalRequestCubit(
        catalog: catalog,
        rentals: rentals,
        changes: sl<RentalsChanges>(),
        carId: args.carId,
        start: args.start,
        end: args.end,
        clock: () => DateTime.utc(2027, 3, 10, 12),
      ),
    );
}

String topLocation(GoRouter router) {
  return router.routerDelegate.currentConfiguration.last.matchedLocation;
}

Future<void> reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Uri _uri(String location) => Uri.parse(location);

final _start = DateTime(2027, 3, 12);
final _end = DateTime(2027, 3, 15);

void main() {
  group('resolveRedirect', () {
    test('unknown and restoring sessions are held on the splash route', () {
      for (final state in const [
        SessionState.unknown(),
        SessionState.restoring(),
      ]) {
        expect(resolveRedirect(state, _uri('/')), AppRoutes.splash);
        expect(resolveRedirect(state, _uri('/login')), AppRoutes.splash);
        expect(resolveRedirect(state, _uri('/cars/5')), AppRoutes.splash);
        expect(resolveRedirect(state, _uri('/splash')), isNull);
      }
    });

    test('CAT-01 a signed-out session browses without a redirect', () {
      const state = SessionState.signedOut();

      for (final location in const [
        '/',
        '/rentals',
        '/account',
        '/cars/5',
        '/login',
        '/register',
        '/forgot-password',
      ]) {
        expect(
          resolveRedirect(state, _uri(location)),
          isNull,
          reason: location,
        );
      }
      expect(resolveRedirect(state, _uri('/splash')), AppRoutes.home);
    });

    test('a signed-out session is sent to login from a protected route', () {
      const state = SessionState.signedOut();

      final redirect = resolveRedirect(
        state,
        _uri('/cars/5/request?start=2027-03-12&end=2027-03-15'),
      );

      expect(redirect, startsWith('/login?from='));
      expect(
        Uri.parse(redirect!).queryParameters['from'],
        '/cars/5/request?start=2027-03-12&end=2027-03-15',
      );
    });

    test('a signed-in session only leaves the splash route', () {
      const state = SessionState.signedIn(UserProfile(username: 'jane'));

      for (final location in const [
        '/',
        '/cars/5',
        '/cars/5/request',
        '/login',
        '/register',
      ]) {
        expect(
          resolveRedirect(state, _uri(location)),
          isNull,
          reason: location,
        );
      }
      expect(resolveRedirect(state, _uri('/splash')), AppRoutes.home);
    });

    test('safeReturn accepts local locations only', () {
      expect(AppRoutes.safeReturn('/cars/5'), '/cars/5');
      expect(AppRoutes.safeReturn('/rentals'), '/rentals');
      expect(AppRoutes.safeReturn('https://evil.test'), isNull);
      expect(AppRoutes.safeReturn('//evil.test'), isNull);
      expect(AppRoutes.safeReturn('/register'), isNull);
      expect(AppRoutes.safeReturn('/splash'), isNull);
      expect(AppRoutes.safeReturn(null), isNull);
    });

    test('only positive integer ids are car ids', () {
      expect(AppRoutes.isCarId('101'), isTrue);
      for (final bad in ['0', '007', '-1', 'abc', '1.5', '', null]) {
        expect(AppRoutes.isCarId(bad), isFalse, reason: '$bad');
      }
    });
  });

  group('resolveRedirect rentals (RNT-03)', () {
    test('a signed-out session is sent to login from a rental detail', () {
      expect(
        resolveRedirect(const SessionState.signedOut(), _uri('/rentals/5')),
        '/login?from=%2Frentals%2F5',
      );
      expect(
        resolveRedirect(const SessionState.signedOut(), _uri('/rentals')),
        isNull,
      );
    });

    test('PAY-01 a signed-out session is sent to login from the pay route', () {
      expect(
        resolveRedirect(const SessionState.signedOut(), _uri('/rentals/5/pay')),
        '/login?from=%2Frentals%2F5%2Fpay',
      );
      expect(AppRoutes.isProtected('/rentals/5/pay'), isTrue);
      expect(AppRoutes.isProtected('/rentals/0/pay'), isFalse);
      expect(AppRoutes.isProtected('/rentals/5/pay/x'), isFalse);
      expect(AppRoutes.rentalPay(5), '/rentals/5/pay');
    });

    test('a signed-in session is never redirected from rental routes', () {
      for (final path in [
        '/rentals',
        '/rentals/5',
        '/rentals/5/pay',
        '/cars/5/request',
      ]) {
        expect(
          resolveRedirect(
            SessionState.signedIn(const UserProfile(username: 'jane')),
            _uri(path),
          ),
          isNull,
          reason: path,
        );
      }
    });
  });

  group('app router', () {
    late SessionCubit session;
    late StreamController<void> signedOut;
    late GoRouter router;
    late FakeCatalogRepository catalog;
    late FakeRentalRepository rentals;
    late FakePaymentRepository payments;
    late FakePaymentSheetGateway gateway;

    setUp(() async {
      await sl.reset();
      signedOut = StreamController<void>.broadcast();
      catalog = FakeCatalogRepository();
      rentals = FakeRentalRepository();
      payments = FakePaymentRepository();
      gateway = FakePaymentSheetGateway();
    });

    tearDown(() async {
      await session.close();
      await signedOut.close();
      await sl.reset();
    });

    Future<_FakeRepository> pumpApp(
      WidgetTester tester, {
      UserProfile? restored,
      Completer<UserProfile?>? gate,
    }) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repository = _FakeRepository(restored: restored)
        ..restoreGate = gate;
      session = SessionCubit(
        repository: repository,
        signedOut: signedOut.stream,
      );
      _registerFactories(
        repository,
        session,
        catalog,
        rentals,
        payments,
        gateway,
      );
      router = buildRouter(session: session);
      await tester.pumpWidget(CarRentalApp(router: router, session: session));
      unawaited(session.restore());
      return repository;
    }

    Future<void> logIn(WidgetTester tester) async {
      final fields = find.descendant(
        of: find.byType(LoginScreen),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.first, 'jane');
      await tester.enterText(fields.last, 'secret-pass');
      await tester.tap(find.text(AuthCopy.loginButton).last);
      await tester.pumpAndSettle();
    }

    testWidgets('AUT-06 shows the splash while the session is restoring', (
      tester,
    ) async {
      final gate = Completer<UserProfile?>();
      await pumpApp(tester, gate: gate);
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text(CatalogCopy.listTitle), findsNothing);

      gate.complete(null);
      await tester.pumpAndSettle();

      expect(find.text(CatalogCopy.listTitle), findsOneWidget);
      expect(find.text(AuthCopy.loginTitle), findsNothing);
    });

    testWidgets('CAT-01 D-10 a guest lands on the car list with the tabs', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();

      expect(find.text('Toyota Corolla'), findsOneWidget);
      expect(find.text(ShellCopy.carsTab), findsOneWidget);
      expect(find.text(ShellCopy.rentalsTab), findsOneWidget);
      expect(find.text(ShellCopy.accountTab), findsOneWidget);
      expect(catalog.searches, hasLength(1));
    });

    testWidgets('CAT-03 a guest opens a car detail and goes back', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Toyota Corolla'));
      await tester.pumpAndSettle();

      expect(find.text(CatalogCopy.specificationsTitle), findsOneWidget);
      expect(find.text(ShellCopy.accountTab), findsNothing);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.text(CatalogCopy.listTitle), findsOneWidget);
    });

    testWidgets('a similar car opens its own detail on top', (tester) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Toyota Corolla'));
      await tester.pumpAndSettle();

      await reveal(tester, find.text('Honda Civic'));
      await tester.tap(find.text('Honda Civic'));
      await tester.pumpAndSettle();

      expect(catalog.carRequests, 2);
      expect(topLocation(router), AppRoutes.carDetail(111));
    });

    testWidgets('AUT-06 a restored session opens the car list and Account', (
      tester,
    ) async {
      await pumpApp(tester, restored: const UserProfile(username: 'jane'));
      await tester.pumpAndSettle();
      expect(find.text(CatalogCopy.listTitle), findsOneWidget);

      await tester.tap(find.text(ShellCopy.accountTab));
      await tester.pumpAndSettle();

      expect(find.text('jane'), findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);
    });

    testWidgets('D-10 guests see the sign-in prompt on Rentals and Account', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text(ShellCopy.rentalsTab));
      await tester.pumpAndSettle();
      expect(find.text(AuthCopy.loginButton), findsOneWidget);

      await tester.tap(find.text(ShellCopy.accountTab));
      await tester.pumpAndSettle();
      expect(find.text(AuthCopy.createAccountLink), findsOneWidget);
    });

    testWidgets('login from the Rentals prompt returns to Rentals', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text(ShellCopy.rentalsTab));
      await tester.pumpAndSettle();

      await tester.tap(find.text(AuthCopy.loginButton));
      await tester.pumpAndSettle();
      expect(find.text(AuthCopy.loginTitle), findsOneWidget);
      await logIn(tester);

      expect(find.text(AuthCopy.loginTitle), findsNothing);
      expect(find.text(RentalsCopy.rentalsTitle), findsOneWidget);
      expect(topLocation(router), AppRoutes.rentals);
    });

    testWidgets('D-15 login from a car detail returns to that car', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Toyota Corolla'));
      await tester.pumpAndSettle();

      await reveal(tester, find.text(CatalogCopy.loginToBook));
      await tester.tap(find.text(CatalogCopy.loginToBook));
      await tester.pumpAndSettle();
      expect(find.text(AuthCopy.loginTitle), findsOneWidget);
      await logIn(tester);

      expect(find.text(AuthCopy.loginTitle), findsNothing);
      expect(find.text(CatalogCopy.specificationsTitle), findsOneWidget);
      expect(topLocation(router), AppRoutes.carDetail(101));
      expect(router.canPop(), isTrue);
      await reveal(tester, find.text(CatalogCopy.requestRental));
      expect(find.text(CatalogCopy.requestRental), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text(CatalogCopy.listTitle), findsOneWidget);
      expect(router.canPop(), isFalse);
    });

    testWidgets('hopping login to register and back keeps the stack below', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Toyota Corolla'));
      await tester.pumpAndSettle();
      await reveal(tester, find.text(CatalogCopy.loginToBook));
      await tester.tap(find.text(CatalogCopy.loginToBook));
      await tester.pumpAndSettle();

      await tester.tap(find.text(AuthCopy.createAccountLink));
      await tester.pumpAndSettle();
      expect(find.text(AuthCopy.registerTitle), findsOneWidget);
      await tester.tap(find.text(AuthCopy.loginLink));
      await tester.pumpAndSettle();
      expect(find.text(AuthCopy.loginTitle), findsOneWidget);
      expect(router.canPop(), isTrue);
      await logIn(tester);

      expect(topLocation(router), AppRoutes.carDetail(101));
      expect(router.canPop(), isTrue);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text(CatalogCopy.listTitle), findsOneWidget);
    });

    testWidgets('the from location survives login to register and back', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text(ShellCopy.accountTab));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AuthCopy.loginButton));
      await tester.pumpAndSettle();

      await tester.tap(find.text(AuthCopy.createAccountLink));
      await tester.pumpAndSettle();
      expect(find.text(AuthCopy.registerTitle), findsOneWidget);

      await tester.tap(find.text(AuthCopy.loginLink));
      await tester.pumpAndSettle();
      await logIn(tester);

      expect(find.text('jane'), findsOneWidget);
    });

    testWidgets('a protected route sends a guest to login and returns', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();

      router.go(AppRoutes.rentalRequest(101, start: _start, end: _end));
      await tester.pumpAndSettle();
      expect(find.text(AuthCopy.loginTitle), findsOneWidget);
      expect(find.text(RentalsCopy.checkoutTitle), findsNothing);

      await logIn(tester);

      expect(topLocation(router), '/cars/101/request');
      expect(find.text(RentalsCopy.checkoutTitle), findsOneWidget);
      expect(router.canPop(), isTrue);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(topLocation(router), AppRoutes.carDetail(101));
      expect(find.text(CatalogCopy.specificationsTitle), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text(CatalogCopy.listTitle), findsOneWidget);
      expect(router.canPop(), isFalse);
    });

    testWidgets('a deep entry on a car detail rebuilds the stack after login', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();

      router.go(
        AppRoutes.authLocation(AppRoutes.login, AppRoutes.carDetail(101)),
      );
      await tester.pumpAndSettle();
      expect(router.canPop(), isFalse);
      await logIn(tester);

      expect(topLocation(router), AppRoutes.carDetail(101));
      expect(router.canPop(), isTrue);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text(CatalogCopy.listTitle), findsOneWidget);
    });

    testWidgets('unknown paths and malformed car ids fall back to the list', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();

      for (final path in ['/nope', '/cars/0', '/cars/007', '/cars/9/x']) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(find.text(CatalogCopy.listTitle), findsOneWidget, reason: path);
      }
    });

    testWidgets('a signed-in user opens the rental request page', (
      tester,
    ) async {
      await pumpApp(tester, restored: const UserProfile(username: 'jane'));
      await tester.pumpAndSettle();

      router.go(AppRoutes.rentalRequest(101, start: _start, end: _end));
      await tester.pumpAndSettle();

      expect(find.text(RentalsCopy.checkoutTitle), findsOneWidget);
      expect(find.text(AuthCopy.loginTitle), findsNothing);
    });

    testWidgets('signed-in Request Rental without dates shows both errors', (
      tester,
    ) async {
      await pumpApp(tester, restored: const UserProfile(username: 'jane'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Toyota Corolla'));
      await tester.pumpAndSettle();

      await reveal(tester, find.text(CatalogCopy.requestRental));
      await tester.tap(find.text(CatalogCopy.requestRental));
      await tester.pumpAndSettle();

      expect(find.text(CatalogCopy.startDateRequired), findsOneWidget);
      expect(find.text(CatalogCopy.endDateRequired), findsOneWidget);
      expect(topLocation(router), AppRoutes.carDetail(101));
    });

    testWidgets('an unknown car id falls back to the car list', (tester) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();

      router.go('/cars/not-a-number');
      await tester.pumpAndSettle();

      expect(find.text(CatalogCopy.listTitle), findsOneWidget);
    });

    testWidgets('a car that does not exist shows the not-found state', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();
      catalog.onCar = (_) => notFound();

      router.go('/cars/404');
      await tester.pumpAndSettle();

      expect(find.text(CatalogCopy.notFoundTitle), findsOneWidget);
      await tester.tap(find.text(CatalogCopy.browseAllCars));
      await tester.pumpAndSettle();
      expect(find.text(CatalogCopy.listTitle), findsOneWidget);
    });

    testWidgets('AUT-01 login signs in and AUT-04 logout returns to the cars', (
      tester,
    ) async {
      final repository = await pumpApp(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text(ShellCopy.accountTab));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AuthCopy.loginButton));
      await tester.pumpAndSettle();
      await logIn(tester);
      expect(find.text('jane'), findsOneWidget);

      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();

      expect(repository.logouts, 1);
      expect(find.text(CatalogCopy.listTitle), findsOneWidget);
      expect(find.text(AuthCopy.loginTitle), findsNothing);

      await tester.tap(find.text(ShellCopy.accountTab));
      await tester.pumpAndSettle();
      expect(find.text(AuthCopy.loginButton), findsOneWidget);
    });

    testWidgets('a wrong password keeps the login screen with the banner', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text(ShellCopy.accountTab));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AuthCopy.loginButton));
      await tester.pumpAndSettle();

      final fields = find.descendant(
        of: find.byType(LoginScreen),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.first, 'jane');
      await tester.enterText(fields.last, 'wrong-pass');
      await tester.tap(find.text(AuthCopy.loginButton).last);
      await tester.pumpAndSettle();

      expect(find.text(AuthCopy.invalidCredentials), findsOneWidget);
    });

    testWidgets('AUT-03 a refresh failure signal keeps browsing as a guest', (
      tester,
    ) async {
      await pumpApp(tester, restored: const UserProfile(username: 'jane'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(ShellCopy.accountTab));
      await tester.pumpAndSettle();
      expect(find.text('jane'), findsOneWidget);

      signedOut.add(null);
      await tester.pumpAndSettle();

      expect(find.text('jane'), findsNothing);
      expect(find.text(AuthCopy.loginButton), findsOneWidget);
      expect(find.text(AuthCopy.loginTitle), findsNothing);
    });

    testWidgets(
      'AUT-03 a refresh failure on a protected route asks to log in',
      (tester) async {
        await pumpApp(tester, restored: const UserProfile(username: 'jane'));
        await tester.pumpAndSettle();
        router.go(AppRoutes.rentalRequest(101, start: _start, end: _end));
        await tester.pumpAndSettle();

        signedOut.add(null);
        await tester.pumpAndSettle();

        expect(find.text(AuthCopy.loginTitle), findsOneWidget);
      },
    );

    testWidgets('signed out users reach register and forgot-password', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text(ShellCopy.accountTab));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AuthCopy.loginButton));
      await tester.pumpAndSettle();

      await tester.tap(find.text(AuthCopy.createAccountLink));
      await tester.pumpAndSettle();
      expect(find.text(AuthCopy.registerTitle), findsOneWidget);

      await tester.tap(find.text(AuthCopy.loginLink));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AuthCopy.forgotPasswordLink));
      await tester.pumpAndSettle();
      expect(find.text(AuthCopy.forgotTitle), findsOneWidget);
      expect(find.text(AuthProposedCopy.resetInBrowserNote), findsOneWidget);
    });

    group('rentals S4', () {
      const jane = UserProfile(username: 'jane');

      Rental created() => Rental(
        id: 1042,
        car: const RentalCar(id: 101, brand: 'Toyota', model: 'Corolla'),
        startDate: _start,
        endDate: _end,
        days: 4,
        dailyPrice: 49.14,
        totalPrice: 196.56,
        currency: 'USD',
        status: RentalStatus.requested,
        createTime: DateTime.now(),
      );

      testWidgets('RNT-03 the Rentals tab lists the signed-in rentals', (
        tester,
      ) async {
        rentals.onMine = () async => [rentalRequested, rentalConfirmedPayable];
        await pumpApp(tester, restored: jane);
        await tester.pumpAndSettle();

        await tester.tap(find.text(ShellCopy.rentalsTab));
        await tester.pumpAndSettle();

        expect(find.text(RentalsCopy.rentalsTitle), findsOneWidget);
        expect(find.text('CR-001042'), findsOneWidget);
        await reveal(tester, find.text('CR-001041'));
        expect(find.text('CR-001041'), findsOneWidget);
        expect(find.text(AuthCopy.loginButton), findsNothing);
        expect(rentals.mineCalls, 1);
      });

      testWidgets(
        'a guest keeps the sign-in prompt and makes no rentals call',
        (tester) async {
          await pumpApp(tester);
          await tester.pumpAndSettle();

          await tester.tap(find.text(ShellCopy.rentalsTab));
          await tester.pumpAndSettle();

          expect(find.text(AuthCopy.loginButton), findsOneWidget);
          expect(find.text(RentalsCopy.rentalsTitle), findsNothing);
          expect(rentals.mineCalls, 0);
        },
      );

      testWidgets('a list card opens the detail and back returns to the list', (
        tester,
      ) async {
        rentals.onMine = () async => [rentalRequested];
        rentals.onRental = (_) async => rentalRequested;
        await pumpApp(tester, restored: jane);
        await tester.pumpAndSettle();
        await tester.tap(find.text(ShellCopy.rentalsTab));
        await tester.pumpAndSettle();

        await tester.tap(find.text('CR-001042'));
        await tester.pumpAndSettle();

        expect(topLocation(router), '/rentals/1042');
        expect(find.text('Rental CR-001042'), findsOneWidget);

        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(topLocation(router), AppRoutes.rentals);
        expect(find.text(RentalsCopy.rentalsTitle), findsOneWidget);
      });

      testWidgets(
        'the rental detail route is protected and returns after login',
        (tester) async {
          rentals.onRental = (_) async => rentalRequested;
          await pumpApp(tester);
          await tester.pumpAndSettle();

          router.go(AppRoutes.rentalDetail(1042));
          await tester.pumpAndSettle();
          expect(find.text(AuthCopy.loginTitle), findsOneWidget);
          expect(rentals.rentalCalls, 0);

          await logIn(tester);

          expect(topLocation(router), '/rentals/1042');
          expect(find.text('Rental CR-001042'), findsOneWidget);
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          expect(topLocation(router), AppRoutes.rentals);
        },
      );

      testWidgets('an id that overflows int64 falls back instead of crashing', (
        tester,
      ) async {
        await pumpApp(tester, restored: const UserProfile(username: 'jane'));
        await tester.pumpAndSettle();
        const huge = '99999999999999999999';

        router.go('/cars/$huge');
        await tester.pumpAndSettle();
        expect(find.text(CatalogCopy.listTitle), findsOneWidget);

        router.go('/cars/$huge/request');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(topLocation(router), isNot(contains(huge)));

        router.go('/rentals/$huge');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(topLocation(router), AppRoutes.rentals);
      });

      testWidgets('an invalid rental id falls back to the Rentals tab', (
        tester,
      ) async {
        await pumpApp(tester, restored: jane);
        await tester.pumpAndSettle();

        for (final path in ['/rentals/abc', '/rentals/0', '/rentals/007']) {
          router.go(path);
          await tester.pumpAndSettle();
          expect(topLocation(router), AppRoutes.rentals, reason: path);
        }
      });

      testWidgets('AUT-03 a forced sign-out on the detail redirects to login', (
        tester,
      ) async {
        rentals.onRental = (_) async => rentalRequested;
        await pumpApp(tester, restored: jane);
        await tester.pumpAndSettle();
        router.go(AppRoutes.rentalDetail(1042));
        await tester.pumpAndSettle();
        expect(find.text('Rental CR-001042'), findsOneWidget);

        signedOut.add(null);
        await tester.pumpAndSettle();

        expect(find.text(AuthCopy.loginTitle), findsOneWidget);
      });

      testWidgets(
        'RNT-01 back stack: detail, request, success, rental detail',
        (tester) async {
          rentals.onRequest = (_) async => created();
          rentals.onMine = () async => [created()];
          rentals.onRental = (_) async => created();
          await pumpApp(tester, restored: jane);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Toyota Corolla'));
          await tester.pumpAndSettle();
          unawaited(
            router.push<void>(
              AppRoutes.rentalRequest(101, start: _start, end: _end),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text(RentalsCopy.checkoutTitle), findsOneWidget);

          await reveal(tester, find.text(RentalsCopy.requestRental));
          await tester.tap(find.text(RentalsCopy.requestRental));
          await tester.pumpAndSettle();
          expect(find.text(RentalsCopy.successTitle), findsOneWidget);
          expect(find.byType(BackButton), findsNothing);
          expect(rentals.requests, hasLength(1));

          await reveal(tester, find.text(RentalsCopy.viewBookingDetails));
          await tester.tap(find.text(RentalsCopy.viewBookingDetails));
          await tester.pumpAndSettle();
          expect(topLocation(router), '/rentals/1042');
          expect(find.text('Rental CR-001042'), findsOneWidget);

          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          expect(topLocation(router), AppRoutes.rentals);
          expect(find.text(RentalsCopy.rentalsTitle), findsOneWidget);
          expect(find.text('CR-001042'), findsOneWidget);
        },
      );

      testWidgets('request back returns to the car detail without sending', (
        tester,
      ) async {
        await pumpApp(tester, restored: jane);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Toyota Corolla'));
        await tester.pumpAndSettle();
        unawaited(
          router.push<void>(
            AppRoutes.rentalRequest(101, start: _start, end: _end),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        expect(topLocation(router), AppRoutes.carDetail(101));
        expect(rentals.requests, isEmpty);
      });

      testWidgets('Return to Home from success goes to the car list', (
        tester,
      ) async {
        rentals.onRequest = (_) async => created();
        await pumpApp(tester, restored: jane);
        await tester.pumpAndSettle();
        router.go(AppRoutes.rentalRequest(101, start: _start, end: _end));
        await tester.pumpAndSettle();
        await reveal(tester, find.text(RentalsCopy.requestRental));
        await tester.tap(find.text(RentalsCopy.requestRental));
        await tester.pumpAndSettle();

        await reveal(tester, find.text(RentalsCopy.returnToHome));
        await tester.tap(find.text(RentalsCopy.returnToHome));
        await tester.pumpAndSettle();

        expect(topLocation(router), AppRoutes.home);
        expect(find.text(CatalogCopy.listTitle), findsOneWidget);
      });
    });

    group('payments S5', () {
      const jane = UserProfile(username: 'jane');

      Future<void> openRentals(WidgetTester tester) async {
        rentals.onMine = () async => [rentalConfirmedPayable];
        rentals.onRental = (_) async => rentalConfirmedPayable;
        payments.onPayment = (_) async =>
            summaryOf(RentalPaymentStatus.pending);
        payments.onIntent = (_) async => intentOf();
        await pumpApp(tester, restored: jane);
        await tester.pumpAndSettle();
        await tester.tap(find.text(ShellCopy.rentalsTab));
        await tester.pumpAndSettle();
      }

      testWidgets(
        'F-07 Pay now on the detail opens the pay route and back returns',
        (tester) async {
          await openRentals(tester);
          await tester.tap(find.text('CR-001041'));
          await tester.pumpAndSettle();
          expect(topLocation(router), '/rentals/1041');

          await reveal(tester, find.text(RentalsCopy.payNow));
          await tester.tap(find.text(RentalsCopy.payNow));
          await tester.pumpAndSettle();

          expect(topLocation(router), '/rentals/1041/pay');
          expect(find.text(PaymentsCopy.screenTitle), findsOneWidget);
          expect(find.text(PaymentsCopy.pay(r'$356.00')), findsOneWidget);
          expect(gateway.requests, isEmpty);

          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          expect(topLocation(router), '/rentals/1041');
        },
      );

      testWidgets('RNT-09 the list Pay Now opens the pay route over the list', (
        tester,
      ) async {
        await openRentals(tester);

        await tester.tap(find.text(RentalAction.pay.label));
        await tester.pumpAndSettle();

        expect(topLocation(router), '/rentals/1041/pay');
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(topLocation(router), AppRoutes.rentals);
        expect(find.text(RentalsCopy.rentalsTitle), findsOneWidget);
      });

      testWidgets('D-20 the Pay entry is on by default', (tester) async {
        await openRentals(tester);

        expect(sl<AppConfig>().payEnabled, isTrue);
        expect(find.text(RentalAction.pay.label), findsOneWidget);
      });

      testWidgets('D-23 a secured intent shows authorized without a sheet', (
        tester,
      ) async {
        await openRentals(tester);
        payments.onIntent = (_) async =>
            intentOf(status: RentalPaymentStatus.authorized, key: null);

        await tester.tap(find.text(RentalAction.pay.label));
        await tester.pumpAndSettle();

        expect(find.text(PaymentsCopy.authorizedTitle), findsOneWidget);
        expect(find.text(PaymentsCopy.authorizedMessage), findsOneWidget);
        expect(gateway.requests, isEmpty);
      });

      testWidgets(
        'PAY-04 a completed sheet polls to authorized and View rental lands on the detail',
        (tester) async {
          await openRentals(tester);
          await tester.tap(find.text(RentalAction.pay.label));
          await tester.pumpAndSettle();
          payments.onPayment = (_) async =>
              summaryOf(RentalPaymentStatus.authorized);

          await tester.tap(find.text(PaymentsCopy.pay(r'$356.00')));
          await tester.pumpAndSettle();

          expect(gateway.requests, hasLength(1));
          expect(find.text(PaymentsCopy.authorizedTitle), findsOneWidget);

          await tester.tap(find.text(PaymentsCopy.viewRental));
          await tester.pumpAndSettle();
          expect(topLocation(router), '/rentals/1041');
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          expect(topLocation(router), AppRoutes.rentals);
        },
      );

      testWidgets(
        'the pay route is protected and returns over the detail after login',
        (tester) async {
          rentals.onRental = (_) async => rentalConfirmedPayable;
          payments.onPayment = (_) async =>
              summaryOf(RentalPaymentStatus.pending);
          payments.onIntent = (_) async => intentOf();
          await pumpApp(tester);
          await tester.pumpAndSettle();

          router.go(AppRoutes.rentalPay(1041));
          await tester.pumpAndSettle();
          expect(find.text(AuthCopy.loginTitle), findsOneWidget);
          expect(payments.intentCalls, 0);

          await logIn(tester);

          expect(topLocation(router), '/rentals/1041/pay');
          expect(find.text(PaymentsCopy.screenTitle), findsOneWidget);
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          expect(topLocation(router), '/rentals/1041');
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          expect(topLocation(router), AppRoutes.rentals);
        },
      );

      testWidgets('a pay route opened cold goes back to the detail', (
        tester,
      ) async {
        rentals.onRental = (_) async => rentalConfirmedPayable;
        payments.onPayment = (_) async =>
            summaryOf(RentalPaymentStatus.pending);
        payments.onIntent = (_) async => intentOf();
        await pumpApp(tester, restored: jane);
        await tester.pumpAndSettle();

        router.go(AppRoutes.rentalPay(1041));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        expect(topLocation(router), '/rentals/1041');
      });

      testWidgets('an invalid or overflowing id on the pay route falls back', (
        tester,
      ) async {
        await pumpApp(tester, restored: jane);
        await tester.pumpAndSettle();

        for (final path in [
          '/rentals/abc/pay',
          '/rentals/0/pay',
          '/rentals/007/pay',
          '/rentals/99999999999999999999/pay',
        ]) {
          router.go(path);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: path);
          expect(topLocation(router), AppRoutes.rentals, reason: path);
        }
        expect(payments.intentCalls, 0);
      });

      testWidgets(
        'AUT-03 a forced sign-out on a pushed pay page goes to login',
        (tester) async {
          await openRentals(tester);
          await tester.tap(find.text(RentalAction.pay.label));
          await tester.pumpAndSettle();
          expect(topLocation(router), '/rentals/1041/pay');

          signedOut.add(null);
          await tester.pumpAndSettle();

          expect(find.text(AuthCopy.loginTitle), findsOneWidget);
          expect(find.text(PaymentsCopy.screenTitle), findsNothing);
        },
      );

      testWidgets(
        'AUT-03 a forced sign-out on a pushed detail goes to login and returns',
        (tester) async {
          await openRentals(tester);
          await tester.tap(find.text('CR-001041'));
          await tester.pumpAndSettle();
          expect(topLocation(router), '/rentals/1041');

          signedOut.add(null);
          await tester.pumpAndSettle();
          expect(find.text(AuthCopy.loginTitle), findsOneWidget);
          expect(find.text('Rental CR-001041'), findsNothing);

          await logIn(tester);

          expect(topLocation(router), '/rentals/1041');
          expect(find.text('Rental CR-001041'), findsOneWidget);
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          expect(topLocation(router), AppRoutes.rentals);
        },
      );

      testWidgets(
        'AUT-03 after a sign-out on a pushed pay page login restores the stack',
        (tester) async {
          await openRentals(tester);
          await tester.tap(find.text(RentalAction.pay.label));
          await tester.pumpAndSettle();

          signedOut.add(null);
          await tester.pumpAndSettle();
          await logIn(tester);

          expect(topLocation(router), '/rentals/1041/pay');
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          expect(topLocation(router), '/rentals/1041');
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          expect(topLocation(router), AppRoutes.rentals);
        },
      );

      testWidgets(
        'AUT-03 a forced sign-out on the pay route redirects to login',
        (tester) async {
          rentals.onRental = (_) async => rentalConfirmedPayable;
          payments.onPayment = (_) async =>
              summaryOf(RentalPaymentStatus.pending);
          payments.onIntent = (_) async => intentOf();
          await pumpApp(tester, restored: jane);
          await tester.pumpAndSettle();
          router.go(AppRoutes.rentalPay(1041));
          await tester.pumpAndSettle();
          expect(find.text(PaymentsCopy.screenTitle), findsOneWidget);

          signedOut.add(null);
          await tester.pumpAndSettle();

          expect(find.text(AuthCopy.loginTitle), findsOneWidget);
        },
      );
    });
  });
}
