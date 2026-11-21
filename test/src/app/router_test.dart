import 'dart:async';

import 'package:car_rental_mobile/src/app/car_rental_app.dart';
import 'package:car_rental_mobile/src/app/composition.dart';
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
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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

void _registerFactories(_FakeRepository repository, SessionCubit session) {
  sl
    ..registerFactory<LoginCubit>(
      () => LoginCubit(repository: repository, session: session),
    )
    ..registerFactory<RegisterCubit>(
      () => RegisterCubit(repository: repository, session: session),
    )
    ..registerFactory<ForgotPasswordCubit>(
      () => ForgotPasswordCubit(repository: repository),
    );
}

void main() {
  group('resolveRedirect', () {
    test('unknown and restoring sessions are held on the splash route', () {
      for (final state in const [
        SessionState.unknown(),
        SessionState.restoring(),
      ]) {
        expect(resolveRedirect(state, AppRoutes.home), AppRoutes.splash);
        expect(resolveRedirect(state, AppRoutes.login), AppRoutes.splash);
        expect(resolveRedirect(state, AppRoutes.splash), isNull);
      }
    });

    test(
      'a signed-out session reaches login, register and forgot-password',
      () {
        const state = SessionState.signedOut();

        expect(resolveRedirect(state, AppRoutes.login), isNull);
        expect(resolveRedirect(state, AppRoutes.register), isNull);
        expect(resolveRedirect(state, AppRoutes.forgotPassword), isNull);
        expect(resolveRedirect(state, AppRoutes.home), AppRoutes.login);
        expect(resolveRedirect(state, AppRoutes.splash), AppRoutes.login);
      },
    );

    test('a signed-in session lands on home from every other route', () {
      const state = SessionState.signedIn(UserProfile(username: 'jane'));

      expect(resolveRedirect(state, AppRoutes.home), isNull);
      expect(resolveRedirect(state, AppRoutes.login), AppRoutes.home);
      expect(resolveRedirect(state, AppRoutes.register), AppRoutes.home);
      expect(resolveRedirect(state, AppRoutes.splash), AppRoutes.home);
    });
  });

  group('app router', () {
    late SessionCubit session;
    late StreamController<void> signedOut;

    setUp(() async {
      await sl.reset();
      signedOut = StreamController<void>.broadcast();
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
      _registerFactories(repository, session);
      await tester.pumpWidget(
        CarRentalApp(
          router: buildRouter(session: session),
          session: session,
        ),
      );
      unawaited(session.restore());
      return repository;
    }

    testWidgets('AUT-06 shows the splash while the session is restoring', (
      tester,
    ) async {
      final gate = Completer<UserProfile?>();
      await pumpApp(tester, gate: gate);
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text(AuthCopy.loginTitle), findsNothing);

      gate.complete(null);
      await tester.pumpAndSettle();

      expect(find.text(AuthCopy.loginTitle), findsOneWidget);
    });

    testWidgets('AUT-06 a restored session opens home with the username', (
      tester,
    ) async {
      await pumpApp(tester, restored: const UserProfile(username: 'jane'));
      await tester.pumpAndSettle();

      expect(find.text('jane'), findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);
    });

    testWidgets('signed out users reach register and forgot-password', (
      tester,
    ) async {
      await pumpApp(tester);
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

    testWidgets('AUT-01 login signs in and AUT-04 logout returns to login', (
      tester,
    ) async {
      final repository = await pumpApp(tester);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'jane');
      await tester.enterText(find.byType(TextField).last, 'secret-pass');
      await tester.tap(find.text(AuthCopy.loginButton));
      await tester.pumpAndSettle();
      expect(find.text('jane'), findsOneWidget);

      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();

      expect(repository.logouts, 1);
      expect(find.text(AuthCopy.loginTitle), findsOneWidget);
    });

    testWidgets('a wrong password keeps the login screen with the banner', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'jane');
      await tester.enterText(find.byType(TextField).last, 'wrong-pass');
      await tester.tap(find.text(AuthCopy.loginButton));
      await tester.pumpAndSettle();

      expect(find.text(AuthCopy.invalidCredentials), findsOneWidget);
    });

    testWidgets('AUT-03 a refresh failure signal sends the user to login', (
      tester,
    ) async {
      await pumpApp(tester, restored: const UserProfile(username: 'jane'));
      await tester.pumpAndSettle();
      expect(find.text('jane'), findsOneWidget);

      signedOut.add(null);
      await tester.pumpAndSettle();

      expect(find.text(AuthCopy.loginTitle), findsOneWidget);
    });
  });
}
