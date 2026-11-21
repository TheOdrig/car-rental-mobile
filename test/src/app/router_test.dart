import 'dart:async';

import 'package:car_rental_mobile/src/app/car_rental_app.dart';
import 'package:car_rental_mobile/src/app/composition.dart';
import 'package:car_rental_mobile/src/app/main_shell.dart';
import 'package:car_rental_mobile/src/app/router.dart';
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
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/fake_catalog_repository.dart';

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

  group('app router', () {
    late SessionCubit session;
    late StreamController<void> signedOut;
    late GoRouter router;
    late FakeCatalogRepository catalog;

    setUp(() async {
      await sl.reset();
      signedOut = StreamController<void>.broadcast();
      catalog = FakeCatalogRepository();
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
      _registerFactories(repository, session, catalog);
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
      expect(find.text('Coming soon.'), findsOneWidget);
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

      router.go(AppRoutes.rentalRequest(101));
      await tester.pumpAndSettle();
      expect(find.text(AuthCopy.loginTitle), findsOneWidget);
      expect(find.text('Coming soon.'), findsNothing);

      await logIn(tester);

      expect(topLocation(router), '/cars/101/request');
      expect(find.text('Coming soon.'), findsOneWidget);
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

    testWidgets('a signed-in user opens the rental request placeholder', (
      tester,
    ) async {
      await pumpApp(tester, restored: const UserProfile(username: 'jane'));
      await tester.pumpAndSettle();

      router.go(AppRoutes.rentalRequest(101));
      await tester.pumpAndSettle();

      expect(find.text('Request Rental'), findsOneWidget);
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
        router.go(AppRoutes.rentalRequest(101));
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
  });
}
