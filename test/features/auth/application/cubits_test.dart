import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:car_rental_mobile/src/features/auth/application/field_issue.dart';
import 'package:car_rental_mobile/src/features/auth/application/forgot_password_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/application/login_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/application/register_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/application/session_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_failure.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_repository.dart';
import 'package:car_rental_mobile/src/features/auth/domain/registration_data.dart';
import 'package:car_rental_mobile/src/features/auth/domain/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements AuthRepository {}

class _MockSession extends Mock implements SessionCubit {}

const _jane = UserProfile(username: 'jane', id: 1);

const _registration = RegistrationData(
  username: 'jane',
  email: 'jane@example.com',
  password: 'secret-pass',
);

void main() {
  setUpAll(() {
    registerFallbackValue(_registration);
    registerFallbackValue(_jane);
  });

  group('SessionCubit', () {
    late _MockRepository repository;
    late StreamController<void> signedOut;

    setUp(() {
      repository = _MockRepository();
      signedOut = StreamController<void>.broadcast();
    });

    tearDown(() => signedOut.close());

    SessionCubit build() => SessionCubit(
      repository: repository,
      signedOut: signedOut.stream,
      restoreBackoff: const [Duration.zero, Duration.zero, Duration.zero],
    );

    blocTest<SessionCubit, SessionState>(
      'AUT-06 restore goes unknown to restoring to signedIn with the profile',
      setUp: () =>
          when(() => repository.restore()).thenAnswer((_) async => _jane),
      build: build,
      act: (cubit) => cubit.restore(),
      expect: () => [
        isA<SessionState>().having(
          (s) => s.status,
          'status',
          SessionStatus.restoring,
        ),
        isA<SessionState>()
            .having((s) => s.status, 'status', SessionStatus.signedIn)
            .having((s) => s.profile, 'profile', _jane),
      ],
    );

    blocTest<SessionCubit, SessionState>(
      'restore without a stored session ends signed out',
      setUp: () =>
          when(() => repository.restore()).thenAnswer((_) async => null),
      build: build,
      act: (cubit) => cubit.restore(),
      expect: () => const [SessionState.restoring(), SessionState.signedOut()],
    );

    blocTest<SessionCubit, SessionState>(
      'restore ends signed out when the profile cannot be fetched',
      setUp: () =>
          when(() => repository.restore()).thenThrow(const NetworkFailure()),
      build: build,
      act: (cubit) => cubit.restore(),
      expect: () => const [SessionState.restoring(), SessionState.signedOut()],
    );

    blocTest<SessionCubit, SessionState>(
      'D-09 restore retries silently and signs in on a later attempt',
      setUp: () {
        var calls = 0;
        when(() => repository.restore()).thenAnswer((_) async {
          calls++;
          if (calls < 3) throw const NetworkFailure();
          return _jane;
        });
      },
      build: build,
      act: (cubit) => cubit.restore(),
      expect: () => [
        const SessionState.restoring(),
        const SessionState.signedIn(_jane),
      ],
      verify: (_) => verify(() => repository.restore()).called(3),
    );

    blocTest<SessionCubit, SessionState>(
      'D-09 restore gives up after three retries and shows login',
      setUp: () =>
          when(() => repository.restore()).thenThrow(const NetworkFailure()),
      build: build,
      act: (cubit) => cubit.restore(),
      expect: () => const [SessionState.restoring(), SessionState.signedOut()],
      verify: (_) => verify(() => repository.restore()).called(4),
    );

    blocTest<SessionCubit, SessionState>(
      'm3 logout signs out even when the repository throws',
      setUp: () => when(() => repository.logout()).thenThrow(StateError('x')),
      build: build,
      seed: () => const SessionState.signedIn(_jane),
      act: (cubit) async {
        try {
          await cubit.logout();
        } on StateError {
          return;
        }
      },
      expect: () => const [SessionState.signedOut()],
    );

    blocTest<SessionCubit, SessionState>(
      'm3 logout is idempotent while pending',
      setUp: () => when(() => repository.logout()).thenAnswer(
        (_) => Future<void>.delayed(const Duration(milliseconds: 10)),
      ),
      build: build,
      seed: () => const SessionState.signedIn(_jane),
      act: (cubit) async {
        await Future.wait([cubit.logout(), cubit.logout()]);
      },
      expect: () => const [SessionState.signedOut()],
      verify: (_) => verify(() => repository.logout()).called(1),
    );

    blocTest<SessionCubit, SessionState>(
      'AUT-03 a forced sign-out from the transport signs the session out',
      build: build,
      seed: () => const SessionState.signedIn(_jane),
      act: (cubit) async {
        signedOut.add(null);
        await Future<void>.delayed(Duration.zero);
      },
      expect: () => const [SessionState.signedOut()],
    );

    blocTest<SessionCubit, SessionState>(
      'a forced sign-out while already signed out emits nothing',
      build: build,
      seed: () => const SessionState.signedOut(),
      act: (cubit) async {
        signedOut.add(null);
        await Future<void>.delayed(Duration.zero);
      },
      expect: () => const <SessionState>[],
    );

    blocTest<SessionCubit, SessionState>(
      'AUT-04 logout calls the repository and signs out',
      setUp: () => when(() => repository.logout()).thenAnswer((_) async {}),
      build: build,
      seed: () => const SessionState.signedIn(_jane),
      act: (cubit) => cubit.logout(),
      expect: () => const [SessionState.signedOut()],
      verify: (_) => verify(() => repository.logout()).called(1),
    );
  });

  group('LoginCubit', () {
    late _MockRepository repository;
    late _MockSession session;

    setUp(() {
      repository = _MockRepository();
      session = _MockSession();
    });

    LoginCubit build() => LoginCubit(repository: repository, session: session);

    blocTest<LoginCubit, LoginState>(
      'AUT-01 success signs the session in',
      setUp: () => when(
        () => repository.login(username: 'jane', password: 'secret-pass'),
      ).thenAnswer((_) async => _jane),
      build: build,
      act: (cubit) => cubit.submit(' jane ', 'secret-pass'),
      expect: () => [
        isA<LoginState>().having(
          (s) => s.phase,
          'phase',
          LoginPhase.submitting,
        ),
        isA<LoginState>().having((s) => s.phase, 'phase', LoginPhase.idle),
      ],
      verify: (_) => verify(() => session.signIn(_jane)).called(1),
    );

    blocTest<LoginCubit, LoginState>(
      'blank fields report required issues without calling the API',
      build: build,
      act: (cubit) => cubit.submit('  ', ''),
      expect: () => [
        isA<LoginState>()
            .having(
              (s) => s.usernameIssue?.kind,
              'username',
              FieldIssueKind.required,
            )
            .having(
              (s) => s.passwordIssue?.kind,
              'password',
              FieldIssueKind.required,
            ),
      ],
      verify: (_) => verifyNever(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
        ),
      ),
    );

    for (final entry in <(AuthFailure, LoginPhase)>[
      (const InvalidCredentialsFailure(), LoginPhase.invalidCredentials),
      (const ValidationFailure({}), LoginPhase.invalidCredentials),
      (const RateLimitedFailure(retryAfterSeconds: 30), LoginPhase.rateLimited),
      (const NetworkFailure(), LoginPhase.failure),
      (const UnknownFailure(statusCode: 500), LoginPhase.failure),
    ]) {
      blocTest<LoginCubit, LoginState>(
        'failure ${entry.$1.runtimeType} ends as ${entry.$2.name}',
        setUp: () => when(
          () => repository.login(
            username: any(named: 'username'),
            password: any(named: 'password'),
          ),
        ).thenThrow(entry.$1),
        build: build,
        act: (cubit) => cubit.submit('jane', 'secret-pass'),
        skip: 1,
        expect: () => [
          isA<LoginState>()
              .having((s) => s.phase, 'phase', entry.$2)
              .having(
                (s) => s.retryAfterSeconds,
                'retry',
                entry.$1 is RateLimitedFailure ? 30 : null,
              ),
        ],
        verify: (_) => verifyNever(() => session.signIn(any())),
      );
    }

    blocTest<LoginCubit, LoginState>(
      'dismissError returns to idle',
      build: build,
      seed: () => const LoginState(phase: LoginPhase.failure),
      act: (cubit) => cubit.dismissError(),
      expect: () => [
        isA<LoginState>().having((s) => s.phase, 'phase', LoginPhase.idle),
      ],
    );
  });

  group('RegisterCubit', () {
    late _MockRepository repository;
    late _MockSession session;

    setUp(() {
      repository = _MockRepository();
      session = _MockSession();
    });

    RegisterCubit build() =>
        RegisterCubit(repository: repository, session: session);

    blocTest<RegisterCubit, RegisterState>(
      'AUT-05 success signs the session in with the returned tokens',
      setUp: () =>
          when(() => repository.register(any())).thenAnswer((_) async => _jane),
      build: build,
      act: (cubit) => cubit.submit(_registration),
      expect: () => [
        isA<RegisterState>().having(
          (s) => s.phase,
          'phase',
          RegisterPhase.submitting,
        ),
        isA<RegisterState>().having(
          (s) => s.phase,
          'phase',
          RegisterPhase.idle,
        ),
      ],
      verify: (_) => verify(() => session.signIn(_jane)).called(1),
    );

    blocTest<RegisterCubit, RegisterState>(
      'invalid input reports field issues without calling the API',
      build: build,
      act: (cubit) => cubit.submit(
        const RegistrationData(
          username: 'ab',
          email: 'nope',
          password: 'short',
        ),
      ),
      expect: () => [
        isA<RegisterState>()
            .having(
              (s) => s.usernameIssue?.kind,
              'username',
              FieldIssueKind.tooShort,
            )
            .having(
              (s) => s.emailIssue?.kind,
              'email',
              FieldIssueKind.invalidEmail,
            )
            .having(
              (s) => s.passwordIssue?.kind,
              'password',
              FieldIssueKind.tooShort,
            ),
      ],
      verify: (_) => verifyNever(() => repository.register(any())),
    );

    blocTest<RegisterCubit, RegisterState>(
      'a 409 conflict shows the conflict state',
      setUp: () =>
          when(() => repository.register(any()))
              .thenThrow(const UserAlreadyExistsFailure()),
      build: build,
      act: (cubit) => cubit.submit(_registration),
      skip: 1,
      expect: () => [
        isA<RegisterState>().having(
          (s) => s.phase,
          'phase',
          RegisterPhase.conflict,
        ),
      ],
    );

    blocTest<RegisterCubit, RegisterState>(
      'a 400 maps server field errors onto the fields',
      setUp: () => when(
        () => repository.register(any()),
      ).thenThrow(const ValidationFailure({'email': 'Email should be valid'})),
      build: build,
      act: (cubit) => cubit.submit(_registration),
      skip: 1,
      expect: () => [
        isA<RegisterState>()
            .having((s) => s.phase, 'phase', RegisterPhase.idle)
            .having(
              (s) => s.emailIssue?.message,
              'email',
              'Email should be valid',
            ),
      ],
    );

    blocTest<RegisterCubit, RegisterState>(
      'a 400 on an unmapped field shows the generic failure',
      setUp: () =>
          when(() => repository.register(any()))
              .thenThrow(const ValidationFailure({'firstName': 'too long'})),
      build: build,
      act: (cubit) => cubit.submit(_registration),
      skip: 1,
      expect: () => [
        isA<RegisterState>().having(
          (s) => s.phase,
          'phase',
          RegisterPhase.failure,
        ),
      ],
    );

    blocTest<RegisterCubit, RegisterState>(
      'a network failure shows the generic failure',
      setUp: () =>
          when(() => repository.register(any()))
              .thenThrow(const NetworkFailure()),
      build: build,
      act: (cubit) => cubit.submit(_registration),
      skip: 1,
      expect: () => [
        isA<RegisterState>().having(
          (s) => s.phase,
          'phase',
          RegisterPhase.failure,
        ),
      ],
    );
  });

  group('ForgotPasswordCubit', () {
    late _MockRepository repository;

    setUp(() => repository = _MockRepository());

    ForgotPasswordCubit build() => ForgotPasswordCubit(repository: repository);

    blocTest<ForgotPasswordCubit, ForgotPasswordState>(
      'AUT-05 success shows the sent confirmation for the address',
      setUp: () =>
          when(() => repository.forgotPassword(any())).thenAnswer((_) async {}),
      build: build,
      act: (cubit) => cubit.submit(' jane@example.com '),
      expect: () => [
        isA<ForgotPasswordState>().having(
          (s) => s.phase,
          'phase',
          ForgotPasswordPhase.submitting,
        ),
        isA<ForgotPasswordState>()
            .having((s) => s.phase, 'phase', ForgotPasswordPhase.sent)
            .having((s) => s.sentTo, 'sentTo', 'jane@example.com'),
      ],
      verify: (_) =>
          verify(() => repository.forgotPassword('jane@example.com')).called(1),
    );

    blocTest<ForgotPasswordCubit, ForgotPasswordState>(
      'an invalid email is rejected on the device',
      build: build,
      act: (cubit) => cubit.submit('jane@'),
      expect: () => [
        isA<ForgotPasswordState>().having(
          (s) => s.emailIssue?.kind,
          'issue',
          FieldIssueKind.invalidEmail,
        ),
      ],
      verify: (_) => verifyNever(() => repository.forgotPassword(any())),
    );

    blocTest<ForgotPasswordCubit, ForgotPasswordState>(
      'a 429 carries the retry seconds',
      setUp: () =>
          when(() => repository.forgotPassword(any()))
              .thenThrow(const RateLimitedFailure(retryAfterSeconds: 120)),
      build: build,
      act: (cubit) => cubit.submit('jane@example.com'),
      skip: 1,
      expect: () => [
        isA<ForgotPasswordState>()
            .having((s) => s.phase, 'phase', ForgotPasswordPhase.rateLimited)
            .having((s) => s.retryAfterSeconds, 'retry', 120),
      ],
    );

    blocTest<ForgotPasswordCubit, ForgotPasswordState>(
      'a network failure shows the generic failure',
      setUp: () =>
          when(() => repository.forgotPassword(any()))
              .thenThrow(const NetworkFailure()),
      build: build,
      act: (cubit) => cubit.submit('jane@example.com'),
      skip: 1,
      expect: () => [
        isA<ForgotPasswordState>().having(
          (s) => s.phase,
          'phase',
          ForgotPasswordPhase.failure,
        ),
      ],
    );

    blocTest<ForgotPasswordCubit, ForgotPasswordState>(
      'reset returns to the empty form',
      build: build,
      seed: () => const ForgotPasswordState(phase: ForgotPasswordPhase.sent),
      act: (cubit) => cubit.reset(),
      expect: () => [
        isA<ForgotPasswordState>().having(
          (s) => s.phase,
          'phase',
          ForgotPasswordPhase.idle,
        ),
      ],
    );
  });
}
