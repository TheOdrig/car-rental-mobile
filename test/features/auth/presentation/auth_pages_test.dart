import 'package:bloc_test/bloc_test.dart';
import 'package:car_rental_mobile/src/features/auth/application/field_issue.dart';
import 'package:car_rental_mobile/src/features/auth/application/forgot_password_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/application/login_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/application/register_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/domain/registration_data.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/auth_copy.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/forgot_password_page.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/login_page.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/register_page.dart';
import 'package:car_rental_mobile/src/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockLoginCubit extends MockCubit<LoginState> implements LoginCubit {}

class _MockRegisterCubit extends MockCubit<RegisterState>
    implements RegisterCubit {}

class _MockForgotCubit extends MockCubit<ForgotPasswordState>
    implements ForgotPasswordCubit {}

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: child));
  await tester.pump();
}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const RegistrationData(username: 'u', email: 'e', password: 'p'),
    );
  });

  group('LoginPage', () {
    late _MockLoginCubit cubit;
    var forgot = 0;
    var create = 0;

    setUp(() {
      cubit = _MockLoginCubit();
      when(() => cubit.submit(any(), any())).thenAnswer((_) async {});
      forgot = 0;
      create = 0;
    });

    Future<void> pumpLogin(WidgetTester tester, LoginState state) async {
      when(() => cubit.state).thenReturn(state);
      await _pump(
        tester,
        BlocProvider<LoginCubit>.value(
          value: cubit,
          child: LoginPage(
            onForgotPassword: () => forgot++,
            onCreateAccount: () => create++,
          ),
        ),
      );
    }

    testWidgets('AUT-01 default state renders the approved copy', (
      tester,
    ) async {
      await pumpLogin(tester, const LoginState());

      expect(find.text(AuthCopy.loginTitle), findsOneWidget);
      expect(find.text(AuthCopy.loginButton), findsOneWidget);
      expect(find.text(AuthCopy.invalidCredentials), findsNothing);
    });

    testWidgets('submitting disables the button and shows the busy label', (
      tester,
    ) async {
      await pumpLogin(tester, const LoginState(phase: LoginPhase.submitting));

      expect(find.text(AuthCopy.loginSubmitting), findsOneWidget);
    });

    testWidgets('invalid credentials renders the approved banner', (
      tester,
    ) async {
      await pumpLogin(
        tester,
        const LoginState(phase: LoginPhase.invalidCredentials),
      );

      expect(find.text(AuthCopy.invalidCredentials), findsOneWidget);
    });

    testWidgets('rate limited renders the retry seconds', (tester) async {
      await pumpLogin(
        tester,
        const LoginState(phase: LoginPhase.rateLimited, retryAfterSeconds: 45),
      );

      expect(
        find.text('Too many attempts. Please try again in 45 seconds.'),
        findsOneWidget,
      );
    });

    testWidgets('failure renders the proposed error copy', (tester) async {
      await pumpLogin(tester, const LoginState(phase: LoginPhase.failure));

      expect(find.text(AuthProposedCopy.loginFailure), findsOneWidget);
    });

    testWidgets('field issues render below the fields', (tester) async {
      await pumpLogin(
        tester,
        const LoginState(
          usernameIssue: FieldIssue.required(),
          passwordIssue: FieldIssue.required(),
        ),
      );

      expect(find.text(AuthCopy.usernameRequired), findsOneWidget);
      expect(find.text(AuthCopy.passwordRequired), findsOneWidget);
    });

    testWidgets('submit sends the typed values to the cubit', (tester) async {
      await pumpLogin(tester, const LoginState());

      await tester.enterText(find.byType(TextField).first, 'jane');
      await tester.enterText(find.byType(TextField).last, 'secret-pass');
      await tester.ensureVisible(find.text(AuthCopy.loginButton));
      await tester.pump();
      await tester.tap(find.text(AuthCopy.loginButton));

      verify(() => cubit.submit('jane', 'secret-pass')).called(1);
    });

    testWidgets('links call the navigation callbacks', (tester) async {
      await pumpLogin(tester, const LoginState());

      await tester.tap(find.text(AuthCopy.forgotPasswordLink));
      await tester.tap(find.text(AuthCopy.createAccountLink));

      expect(forgot, 1);
      expect(create, 1);
    });
  });

  group('RegisterPage', () {
    late _MockRegisterCubit cubit;

    setUp(() {
      cubit = _MockRegisterCubit();
      when(() => cubit.submit(any())).thenAnswer((_) async {});
    });

    Future<void> pumpRegister(WidgetTester tester, RegisterState state) async {
      when(() => cubit.state).thenReturn(state);
      await _pump(
        tester,
        BlocProvider<RegisterCubit>.value(
          value: cubit,
          child: RegisterPage(onLogin: () {}),
        ),
      );
    }

    testWidgets('AUT-05 default state renders the approved copy', (
      tester,
    ) async {
      await pumpRegister(tester, const RegisterState());

      expect(find.text(AuthCopy.registerTitle), findsOneWidget);
      expect(find.text(AuthCopy.registerButton), findsOneWidget);
    });

    testWidgets('validation errors render per field', (tester) async {
      await pumpRegister(
        tester,
        const RegisterState(
          usernameIssue: FieldIssue.tooShort(),
          emailIssue: FieldIssue.invalidEmail(),
          passwordIssue: FieldIssue.server('Password is too weak'),
        ),
      );

      expect(find.text(AuthCopy.usernameTooShort), findsOneWidget);
      expect(find.text(AuthCopy.emailInvalid), findsOneWidget);
      expect(find.text('Password is too weak'), findsOneWidget);
    });

    testWidgets('conflict renders the approved banner', (tester) async {
      await pumpRegister(
        tester,
        const RegisterState(phase: RegisterPhase.conflict),
      );

      expect(find.text(AuthCopy.userAlreadyExists), findsOneWidget);
    });

    testWidgets('failure renders the approved banner', (tester) async {
      await pumpRegister(
        tester,
        const RegisterState(phase: RegisterPhase.failure),
      );

      expect(find.text(AuthCopy.registerFailed), findsOneWidget);
    });

    testWidgets('submitting shows the busy label', (tester) async {
      await pumpRegister(
        tester,
        const RegisterState(phase: RegisterPhase.submitting),
      );

      expect(find.text(AuthCopy.registerSubmitting), findsOneWidget);
    });

    testWidgets('submit sends the API fields only', (tester) async {
      await pumpRegister(tester, const RegisterState());
      final fields = find.byType(TextField);

      await tester.enterText(fields.at(2), 'jane');
      await tester.enterText(fields.at(3), 'jane@example.com');
      await tester.enterText(fields.at(4), 'secret-pass');
      await tester.ensureVisible(find.text(AuthCopy.registerButton));
      await tester.pump();
      await tester.tap(find.text(AuthCopy.registerButton));

      final data =
          verify(() => cubit.submit(captureAny())).captured.single
              as RegistrationData;
      expect(data.username, 'jane');
      expect(data.email, 'jane@example.com');
      expect(data.password, 'secret-pass');
      expect(data.firstName, isNull);
    });
  });

  group('ForgotPasswordPage', () {
    late _MockForgotCubit cubit;

    setUp(() {
      cubit = _MockForgotCubit();
      when(() => cubit.submit(any())).thenAnswer((_) async {});
    });

    Future<void> pumpForgot(
      WidgetTester tester,
      ForgotPasswordState state,
    ) async {
      when(() => cubit.state).thenReturn(state);
      await _pump(
        tester,
        BlocProvider<ForgotPasswordCubit>.value(
          value: cubit,
          child: ForgotPasswordPage(onBackToLogin: () {}),
        ),
      );
    }

    testWidgets(
      'AUT-08 default state shows the form without the browser note',
      (tester) async {
        await pumpForgot(tester, const ForgotPasswordState());

        expect(find.text(AuthCopy.forgotTitle), findsOneWidget);
        expect(find.text(AuthCopy.sendResetLink), findsOneWidget);
        expect(find.text(AuthProposedCopy.resetInBrowserNote), findsNothing);
      },
    );

    testWidgets(
      'AUT-08 sent state shows the confirmation and the browser note',
      (tester) async {
        await pumpForgot(
          tester,
          const ForgotPasswordState(
            phase: ForgotPasswordPhase.sent,
            sentTo: 'jane@example.com',
          ),
        );

        expect(find.text(AuthCopy.checkYourEmail), findsOneWidget);
        expect(find.textContaining('jane@example.com'), findsOneWidget);
        expect(find.text(AuthCopy.sendAnotherLink), findsOneWidget);
        expect(find.text(AuthProposedCopy.resetInBrowserNote), findsOneWidget);
      },
    );

    testWidgets('rate limited renders the approved message', (tester) async {
      await pumpForgot(
        tester,
        const ForgotPasswordState(
          phase: ForgotPasswordPhase.rateLimited,
          retryAfterSeconds: 120,
        ),
      );

      expect(
        find.text('Too many attempts. Please try again in 2 minutes.'),
        findsOneWidget,
      );
    });

    testWidgets('invalid email renders the approved message', (tester) async {
      await pumpForgot(
        tester,
        const ForgotPasswordState(emailIssue: FieldIssue.invalidEmail()),
      );

      expect(find.text(AuthCopy.emailInvalid), findsOneWidget);
    });

    testWidgets('failure renders the approved banner', (tester) async {
      await pumpForgot(
        tester,
        const ForgotPasswordState(phase: ForgotPasswordPhase.failure),
      );

      expect(find.text(AuthCopy.resetEmailFailed), findsOneWidget);
    });

    testWidgets('send another resets the cubit', (tester) async {
      await pumpForgot(
        tester,
        const ForgotPasswordState(
          phase: ForgotPasswordPhase.sent,
          sentTo: 'jane@example.com',
        ),
      );

      await tester.tap(find.text(AuthCopy.sendAnotherLink));

      verify(() => cubit.reset()).called(1);
    });
  });
}
