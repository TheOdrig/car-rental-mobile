import 'dart:async';

import 'package:car_rental_mobile/src/app/composition.dart';
import 'package:car_rental_mobile/src/features/auth/application/forgot_password_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/application/login_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/application/register_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/application/session_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/forgot_password_page.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/login_page.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/register_page.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/splash_page.dart';
import 'package:car_rental_mobile/src/features/home/presentation/home_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

abstract final class AppRoutes {
  static const home = '/';
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';

  static const _signedOutRoutes = {login, register, forgotPassword};

  static bool isSignedOutRoute(String location) =>
      _signedOutRoutes.contains(location);
}

String? resolveRedirect(SessionState session, String location) {
  switch (session.status) {
    case SessionStatus.unknown:
    case SessionStatus.restoring:
      return location == AppRoutes.splash ? null : AppRoutes.splash;
    case SessionStatus.signedOut:
      return AppRoutes.isSignedOutRoute(location) ? null : AppRoutes.login;
    case SessionStatus.signedIn:
      return location == AppRoutes.home ? null : AppRoutes.home;
  }
}

GoRouter buildRouter({required SessionCubit session}) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: _StreamListenable(session.stream),
    redirect: (context, state) =>
        resolveRedirect(session.state, state.uri.path),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => BlocProvider(
          create: (_) => sl<LoginCubit>(),
          child: LoginPage(
            onForgotPassword: () => context.go(AppRoutes.forgotPassword),
            onCreateAccount: () => context.go(AppRoutes.register),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => BlocProvider(
          create: (_) => sl<RegisterCubit>(),
          child: RegisterPage(onLogin: () => context.go(AppRoutes.login)),
        ),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => BlocProvider(
          create: (_) => sl<ForgotPasswordCubit>(),
          child: ForgotPasswordPage(
            onBackToLogin: () => context.go(AppRoutes.login),
          ),
        ),
      ),
    ],
  );
}

class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<Object?> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
