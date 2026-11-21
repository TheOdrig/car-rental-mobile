import 'package:car_rental_mobile/src/app/app_config.dart';
import 'package:car_rental_mobile/src/features/auth/application/forgot_password_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/application/login_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/application/register_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/application/session_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/data/auth_api.dart';
import 'package:car_rental_mobile/src/features/auth/data/default_auth_repository.dart';
import 'package:car_rental_mobile/src/features/auth/data/profile_api.dart';
import 'package:car_rental_mobile/src/features/auth/data/token_vault.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_repository.dart';
import 'package:car_rental_mobile/src/network/dio_factory.dart';
import 'package:car_rental_mobile/src/network/session_tokens.dart';
import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

final GetIt sl = GetIt.instance;

const _authDio = 'auth';
const _authorizedDio = 'authorized';

void registerDependencies(GetIt locator, {required AppConfig config}) {
  locator
    ..registerSingleton<AppConfig>(config)
    ..registerLazySingleton<SignedOutSignal>(SignedOutSignal.new)
    ..registerLazySingleton<TokenVault>(TokenVault.new)
    ..registerLazySingleton<TokenStore>(() => locator<TokenVault>())
    ..registerLazySingleton<Dio>(
      () => createDio(baseUri: locator<AppConfig>().apiBaseUri),
      instanceName: _authDio,
    )
    ..registerLazySingleton<AuthApi>(
      () => AuthApi(dio: locator<Dio>(instanceName: _authDio)),
    )
    ..registerLazySingleton<Dio>(
      () => createAuthorizedDio(
        baseUri: locator<AppConfig>().apiBaseUri,
        store: locator<TokenStore>(),
        refresher: locator<AuthApi>(),
        signedOut: locator<SignedOutSignal>(),
      ),
      instanceName: _authorizedDio,
    )
    ..registerLazySingleton<ProfileApi>(
      () => ProfileApi(dio: locator<Dio>(instanceName: _authorizedDio)),
    )
    ..registerLazySingleton<AuthRepository>(
      () => DefaultAuthRepository(
        authApi: locator<AuthApi>(),
        profileApi: locator<ProfileApi>(),
        store: locator<TokenStore>(),
      ),
    )
    ..registerLazySingleton<SessionCubit>(
      () => SessionCubit(
        repository: locator<AuthRepository>(),
        signedOut: locator<SignedOutSignal>().stream,
      ),
    )
    ..registerFactory<LoginCubit>(
      () => LoginCubit(
        repository: locator<AuthRepository>(),
        session: locator<SessionCubit>(),
      ),
    )
    ..registerFactory<RegisterCubit>(
      () => RegisterCubit(
        repository: locator<AuthRepository>(),
        session: locator<SessionCubit>(),
      ),
    )
    ..registerFactory<ForgotPasswordCubit>(
      () => ForgotPasswordCubit(repository: locator<AuthRepository>()),
    );
}
