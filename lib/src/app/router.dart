import 'dart:async';

import 'package:car_rental_mobile/src/app/app_config.dart';
import 'package:car_rental_mobile/src/app/composition.dart';
import 'package:car_rental_mobile/src/app/main_shell.dart';
import 'package:car_rental_mobile/src/features/auth/application/forgot_password_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/application/login_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/application/register_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/application/session_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/domain/user_profile.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/forgot_password_page.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/login_page.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/register_page.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/splash_page.dart';
import 'package:car_rental_mobile/src/features/catalog/application/car_detail_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/application/car_list_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/application/filter_options_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/calendar_dates.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/car_detail_page.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/car_list_page.dart';
import 'package:car_rental_mobile/src/features/damages/application/damage_detail_cubit.dart';
import 'package:car_rental_mobile/src/features/damages/application/damage_dispute_cubit.dart';
import 'package:car_rental_mobile/src/features/damages/application/damage_list_cubit.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_detail_page.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_dispute_page.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_list_page.dart';
import 'package:car_rental_mobile/src/features/payments/application/pay_rental_cubit.dart';
import 'package:car_rental_mobile/src/features/payments/presentation/pay_rental_page.dart';
import 'package:car_rental_mobile/src/features/profile/application/account_cubit.dart';
import 'package:car_rental_mobile/src/features/profile/application/change_password_cubit.dart';
import 'package:car_rental_mobile/src/features/profile/application/profile_edit_cubit.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/domain/secure_image_loader.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/account_page.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/change_password_page.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_edit_page.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/secure_image.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/secure_image_view.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_detail_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_list_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_request_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_detail_page.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_list_page.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_request_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

abstract final class AppRoutes {
  static const home = '/';
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const rentals = '/rentals';
  static const account = '/account';
  static const carDetailPattern = '/cars/:id';
  static const rentalRequestPattern = '/cars/:id/request';
  static const rentalDetailPattern = '/rentals/:id';
  static const rentalPayPattern = '/rentals/:id/pay';
  static const profileEdit = '/account/profile';
  static const security = '/account/security';
  static const damages = '/account/damages';
  static const damageDetailPattern = '/damages/:id';
  static const damageDisputePattern = '/damages/:id/dispute';
  static const fromParam = 'from';

  static const _authRoutes = {login, register, forgotPassword};

  static final _protected = RegExp(
    r'^(/cars/[1-9][0-9]*/request|/rentals/[1-9][0-9]*(/pay)?'
    r'|/account/(profile|security|damages)|/damages/[1-9][0-9]*(/dispute)?)$',
  );
  static final _carId = RegExp(r'^[1-9][0-9]*$');

  static bool isCarId(String? value) {
    return value != null &&
        _carId.hasMatch(value) &&
        int.tryParse(value) != null;
  }

  static bool isRentalId(String? value) => isCarId(value);

  static String rentalDetail(int id) => '/rentals/$id';

  static String rentalPay(int id) => '/rentals/$id/pay';

  static String damageDetail(int id) => '/damages/$id';

  static String damageDispute(int id) => '/damages/$id/dispute';

  static bool isAuthRoute(String path) => _authRoutes.contains(path);

  static bool isProtected(String path) => _protected.hasMatch(path);

  static String carDetail(int id) => '/cars/$id';

  static String rentalRequest(int id, {DateTime? start, DateTime? end}) {
    return Uri(
      path: '/cars/$id/request',
      queryParameters: {
        if (start != null) 'start': apiDate(start),
        if (end != null) 'end': apiDate(end),
      },
    ).toString();
  }

  static String authLocation(String path, String? from) {
    if (from == null || from.isEmpty) return path;
    return Uri(path: path, queryParameters: {fromParam: from}).toString();
  }

  static String? safeReturn(String? from) {
    if (from == null || !from.startsWith('/') || from.startsWith('//')) {
      return null;
    }
    final path = Uri.tryParse(from)?.path;
    if (path == null || path == splash || isAuthRoute(path)) return null;
    return from;
  }
}

String? resolveRedirect(SessionState session, Uri uri) {
  final path = uri.path;
  switch (session.status) {
    case SessionStatus.unknown:
    case SessionStatus.restoring:
      return path == AppRoutes.splash ? null : AppRoutes.splash;
    case SessionStatus.signedOut:
      if (path == AppRoutes.splash) return AppRoutes.home;
      if (AppRoutes.isProtected(path)) {
        return AppRoutes.authLocation(AppRoutes.login, uri.toString());
      }
      return null;
    case SessionStatus.signedIn:
      return path == AppRoutes.splash ? AppRoutes.home : null;
  }
}

GoRouter buildRouter({required SessionCubit session}) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: _StreamListenable(session.stream),
    onException: (context, state, router) => router.go(AppRoutes.home),
    redirect: (context, state) => resolveRedirect(session.state, state.uri),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MainShell(
          currentTab: MainTab.values[shell.currentIndex],
          onSelectTab: (tab) => shell.goBranch(
            tab.index,
            initialLocation: tab.index == shell.currentIndex,
          ),
          body: shell,
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => MultiBlocProvider(
                  providers: [
                    BlocProvider<CarListCubit>(
                      create: (_) => sl<CarListCubit>()..load(),
                    ),
                    BlocProvider<FilterOptionsCubit>(
                      create: (_) => sl<FilterOptionsCubit>(),
                    ),
                  ],
                  child: CarListPage(
                    onOpenCar: (id) =>
                        unawaited(context.push<void>(AppRoutes.carDetail(id))),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.rentals,
                builder: (context, state) => _TabGate(
                  title: ShellCopy.rentalsTab,
                  location: state.uri.toString(),
                  signedIn: BlocProvider<RentalListCubit>(
                    create: (_) => sl<RentalListCubit>()..load(),
                    child: RentalListPage(
                      payEnabled: sl<AppConfig>().payEnabled,
                      onBrowseCars: () => context.go(AppRoutes.home),
                      onOpenRental: (id) => unawaited(
                        context.push<void>(AppRoutes.rentalDetail(id)),
                      ),
                      onOpenCar: (id) => unawaited(
                        context.push<void>(AppRoutes.carDetail(id)),
                      ),
                      onPay: (rental) => unawaited(
                        context.push<void>(AppRoutes.rentalPay(rental.id)),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.account,
                builder: (context, state) {
                  final router = GoRouter.of(context);
                  final cubit = context.read<SessionCubit>();
                  return _TabGate(
                    title: ShellCopy.accountTab,
                    location: state.uri.toString(),
                    signedIn: BlocProvider<AccountCubit>(
                      create: (_) => sl<AccountCubit>(
                        param1: _sessionDetails(cubit.state.profile),
                      )..refresh(),
                      child: AccountPage(
                        imageBuilder: _imageBuilder(),
                        onOpenProfile: () => unawaited(
                          context.push<void>(AppRoutes.profileEdit),
                        ),
                        onOpenSecurity: () =>
                            unawaited(context.push<void>(AppRoutes.security)),
                        onOpenDamages: () =>
                            unawaited(context.push<void>(AppRoutes.damages)),
                        onLogout: () => unawaited(() async {
                          await cubit.logout();
                          router.go(AppRoutes.home);
                        }()),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.carDetailPattern,
        redirect: (context, state) =>
            AppRoutes.isCarId(state.pathParameters['id'])
            ? null
            : AppRoutes.home,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '')!;
          return BlocProvider<CarDetailCubit>(
            create: (_) => sl<CarDetailCubit>(param1: id)..load(),
            child: CarDetailPage(
              onBack: () =>
                  context.canPop() ? context.pop() : context.go(AppRoutes.home),
              onBrowseCars: () => context.go(AppRoutes.home),
              onLogin: () => unawaited(
                context.push<void>(
                  AppRoutes.authLocation(AppRoutes.login, state.uri.toString()),
                ),
              ),
              onRequestRental: (carId, start, end) => unawaited(
                context.push<void>(
                  AppRoutes.rentalRequest(carId, start: start, end: end),
                ),
              ),
              onOpenCar: (carId) =>
                  unawaited(context.push<void>(AppRoutes.carDetail(carId))),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.rentalRequestPattern,
        redirect: (context, state) =>
            AppRoutes.isCarId(state.pathParameters['id'])
            ? null
            : AppRoutes.home,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '')!;
          final args = RentalRequestArgs(
            carId: id,
            start: parseApiDate(state.uri.queryParameters['start']),
            end: parseApiDate(state.uri.queryParameters['end']),
          );
          return _SignedOutGuard(
            location: state.uri.toString(),
            child: BlocProvider<RentalRequestCubit>(
              create: (_) => sl<RentalRequestCubit>(param1: args)..load(),
              child: RentalRequestPage(
                onBack: () => context.canPop()
                    ? context.pop()
                    : context.go(AppRoutes.home),
                onBrowseCars: () => context.go(AppRoutes.home),
                onChooseDifferentDates: () => context.canPop()
                    ? context.pop()
                    : context.go(AppRoutes.carDetail(id)),
                onOpenRentals: () => context.go(AppRoutes.rentals),
                onViewRental: (rentalId) {
                  context.go(AppRoutes.rentals);
                  unawaited(
                    context.push<void>(AppRoutes.rentalDetail(rentalId)),
                  );
                },
                onReturnHome: () => context.go(AppRoutes.home),
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.rentalDetailPattern,
        redirect: (context, state) =>
            AppRoutes.isRentalId(state.pathParameters['id'])
            ? null
            : AppRoutes.rentals,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '')!;
          return _SignedOutGuard(
            location: state.uri.toString(),
            child: BlocProvider<RentalDetailCubit>(
              create: (_) => sl<RentalDetailCubit>(param1: id)..load(),
              child: RentalDetailPage(
                payEnabled: sl<AppConfig>().payEnabled,
                onBack: () => context.canPop()
                    ? context.pop()
                    : context.go(AppRoutes.rentals),
                onOpenRentals: () => context.go(AppRoutes.rentals),
                onBrowseCars: () => context.go(AppRoutes.home),
                onOpenCar: (carId) =>
                    unawaited(context.push<void>(AppRoutes.carDetail(carId))),
                onPay: (rental) => unawaited(
                  context.push<void>(AppRoutes.rentalPay(rental.id)),
                ),
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.rentalPayPattern,
        redirect: (context, state) =>
            AppRoutes.isRentalId(state.pathParameters['id'])
            ? null
            : AppRoutes.rentals,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '')!;
          void viewRental() {
            context.go(AppRoutes.rentals);
            unawaited(context.push<void>(AppRoutes.rentalDetail(id)));
          }

          return _SignedOutGuard(
            location: state.uri.toString(),
            child: BlocProvider<PayRentalCubit>(
              create: (_) => sl<PayRentalCubit>(param1: id)..prepare(),
              child: PayRentalPage(
                onBack: () => context.canPop() ? context.pop() : viewRental(),
                onViewRental: viewRental,
                onMyRentals: () => context.go(AppRoutes.rentals),
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.profileEdit,
        builder: (context, state) => _SignedOutGuard(
          location: state.uri.toString(),
          child: BlocProvider<ProfileEditCubit>(
            create: (_) => sl<ProfileEditCubit>()..load(),
            child: ProfileEditPage(
              imageBuilder: _imageBuilder(),
              onBack: () => _backTo(context, AppRoutes.account),
            ),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.security,
        builder: (context, state) => _SignedOutGuard(
          location: AppRoutes.account,
          child: BlocProvider<ChangePasswordCubit>(
            create: (_) => sl<ChangePasswordCubit>(),
            child: ChangePasswordPage(
              onBack: () => _backTo(context, AppRoutes.account),
            ),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.damages,
        builder: (context, state) => _SignedOutGuard(
          location: state.uri.toString(),
          child: BlocProvider<DamageListCubit>(
            create: (_) => sl<DamageListCubit>()..load(),
            child: DamageListPage(
              onBack: () => _backTo(context, AppRoutes.account),
              onOpenDamage: (id) =>
                  unawaited(context.push<void>(AppRoutes.damageDetail(id))),
              onDispute: (id) => unawaited(
                context.push<void>(AppRoutes.damageDispute(id), extra: true),
              ),
            ),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.damageDetailPattern,
        redirect: (context, state) =>
            AppRoutes.isRentalId(state.pathParameters['id'])
            ? null
            : AppRoutes.damages,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '')!;
          return _SignedOutGuard(
            location: state.uri.toString(),
            child: BlocProvider<DamageDetailCubit>(
              create: (_) => sl<DamageDetailCubit>(param1: id)..load(),
              child: DamageDetailPage(
                imageBuilder: _imageBuilder(),
                onBack: () => _backTo(context, AppRoutes.damages),
                onDispute: () =>
                    unawaited(context.push<void>(AppRoutes.damageDispute(id))),
                onOpenRental: (rentalId) => unawaited(
                  context.push<void>(AppRoutes.rentalDetail(rentalId)),
                ),
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.damageDisputePattern,
        redirect: (context, state) =>
            AppRoutes.isRentalId(state.pathParameters['id'])
            ? null
            : AppRoutes.damages,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '')!;
          final fromList = state.extra == true;
          return _SignedOutGuard(
            location: state.uri.toString(),
            child: BlocProvider<DamageDisputeCubit>(
              create: (_) => sl<DamageDisputeCubit>(param1: id),
              child: DamageDisputePage(
                onCancel: () => _backTo(context, AppRoutes.damageDetail(id)),
                onDone: () {
                  if (fromList) {
                    context.pushReplacement(AppRoutes.damageDetail(id));
                  } else {
                    _backTo(context, AppRoutes.damageDetail(id));
                  }
                },
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) {
          final from = state.uri.queryParameters[AppRoutes.fromParam];
          return BlocProvider(
            create: (_) => sl<LoginCubit>(),
            child: _ReturnOnSignIn(
              from: from,
              child: LoginPage(
                onForgotPassword: () => context.pushReplacement(
                  AppRoutes.authLocation(AppRoutes.forgotPassword, from),
                ),
                onCreateAccount: () => context.pushReplacement(
                  AppRoutes.authLocation(AppRoutes.register, from),
                ),
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) {
          final from = state.uri.queryParameters[AppRoutes.fromParam];
          return BlocProvider(
            create: (_) => sl<RegisterCubit>(),
            child: _ReturnOnSignIn(
              from: from,
              child: RegisterPage(
                onLogin: () => context.pushReplacement(
                  AppRoutes.authLocation(AppRoutes.login, from),
                ),
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) {
          final from = state.uri.queryParameters[AppRoutes.fromParam];
          return BlocProvider(
            create: (_) => sl<ForgotPasswordCubit>(),
            child: ForgotPasswordPage(
              onBackToLogin: () => context.pushReplacement(
                AppRoutes.authLocation(AppRoutes.login, from),
              ),
            ),
          );
        },
      ),
    ],
  );
}

void _backTo(BuildContext context, String fallback) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(fallback);
  }
}

SecureImageBuilder _imageBuilder() =>
    secureImageBuilder(sl<SecureImageLoader>());

ProfileDetails _sessionDetails(UserProfile? profile) {
  return ProfileDetails(
    id: profile?.id ?? 0,
    username: profile?.username ?? '',
    email: profile?.email,
    firstName: profile?.firstName,
    lastName: profile?.lastName,
    phone: profile?.phone,
    emailVerified: profile?.emailVerified,
  );
}

class _ReturnOnSignIn extends StatefulWidget {
  const _ReturnOnSignIn({required this.from, required this.child});

  final String? from;
  final Widget child;

  @override
  State<_ReturnOnSignIn> createState() => _ReturnOnSignInState();
}

class _ReturnOnSignInState extends State<_ReturnOnSignIn> {
  @override
  void initState() {
    super.initState();
    if (context.read<SessionCubit>().state.status == SessionStatus.signedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _returnToTarget(GoRouter.of(context), widget.from);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SessionCubit, SessionState>(
      listenWhen: (previous, current) =>
          current.status == SessionStatus.signedIn &&
          previous.status != SessionStatus.signedIn,
      listener: (context, state) {
        final router = GoRouter.of(context);
        if (router.canPop()) {
          router.pop();
        } else {
          _returnToTarget(router, widget.from);
        }
      },
      child: widget.child,
    );
  }
}

void _returnToTarget(GoRouter router, String? from) {
  final target = AppRoutes.safeReturn(from) ?? AppRoutes.home;
  final path = Uri.parse(target).path;
  final request = RegExp(r'^/cars/([1-9][0-9]*)/request$').firstMatch(path);
  final detail = RegExp(r'^/cars/([1-9][0-9]*)$').firstMatch(path);
  final pay = RegExp(r'^/rentals/([1-9][0-9]*)/pay$').firstMatch(path);
  if (pay != null) {
    final id = int.tryParse(pay.group(1)!);
    router.go(AppRoutes.rentals);
    if (id != null) unawaited(router.push<void>(AppRoutes.rentalDetail(id)));
    unawaited(router.push<void>(target));
    return;
  }
  if (RegExp(r'^/rentals/[1-9][0-9]*$').hasMatch(path)) {
    router.go(AppRoutes.rentals);
    unawaited(router.push<void>(target));
    return;
  }
  final account = RegExp(r'^/account/(profile|security|damages)$')
      .hasMatch(path);
  final damage = RegExp(r'^/damages/([1-9][0-9]*)(/dispute)?$')
      .firstMatch(path);
  if (account) {
    router.go(AppRoutes.account);
    unawaited(router.push<void>(target));
    return;
  }
  if (damage != null) {
    final id = int.tryParse(damage.group(1)!);
    router.go(AppRoutes.account);
    unawaited(router.push<void>(AppRoutes.damages));
    if (id != null && damage.group(2) != null) {
      unawaited(router.push<void>(AppRoutes.damageDetail(id)));
    }
    unawaited(router.push<void>(target));
    return;
  }
  if (request == null && detail == null) {
    router.go(target);
    return;
  }
  router.go(AppRoutes.home);
  if (request != null) {
    final id = int.tryParse(request.group(1)!);
    if (id == null) return;
    unawaited(router.push<void>(AppRoutes.carDetail(id)));
  }
  unawaited(router.push<void>(target));
}

class _SignedOutGuard extends StatelessWidget {
  const _SignedOutGuard({required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<SessionCubit, SessionState>(
      listenWhen: (previous, current) =>
          current.status == SessionStatus.signedOut &&
          previous.status != SessionStatus.signedOut,
      listener: (context, state) =>
          GoRouter.of(context)
              .go(AppRoutes.authLocation(AppRoutes.login, location)),
      child: child,
    );
  }
}

class _TabGate extends StatelessWidget {
  const _TabGate({
    required this.title,
    required this.location,
    required this.signedIn,
  });

  final String title;
  final String location;
  final Widget signedIn;

  @override
  Widget build(BuildContext context) {
    final isSignedIn = context.select<SessionCubit, bool>(
      (session) => session.state.status == SessionStatus.signedIn,
    );
    if (isSignedIn) return signedIn;
    return GuestSignInPrompt(
      title: title,
      onLogin: () => unawaited(
        context.push<void>(AppRoutes.authLocation(AppRoutes.login, location)),
      ),
      onCreateAccount: () => unawaited(
        context.push<void>(
          AppRoutes.authLocation(AppRoutes.register, location),
        ),
      ),
    );
  }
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
