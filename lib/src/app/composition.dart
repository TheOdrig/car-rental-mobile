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
import 'package:car_rental_mobile/src/features/catalog/application/car_detail_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/application/car_list_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/application/filter_options_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/data/catalog_api.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/catalog_repository.dart';
import 'package:car_rental_mobile/src/features/damages/application/damage_detail_cubit.dart';
import 'package:car_rental_mobile/src/features/damages/application/damage_dispute_cubit.dart';
import 'package:car_rental_mobile/src/features/damages/application/damage_list_cubit.dart';
import 'package:car_rental_mobile/src/features/damages/application/damages_changes.dart';
import 'package:car_rental_mobile/src/features/damages/data/damage_api.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_repository.dart';
import 'package:car_rental_mobile/src/features/payments/application/pay_rental_cubit.dart';
import 'package:car_rental_mobile/src/features/payments/data/payment_api.dart';
import 'package:car_rental_mobile/src/features/payments/data/stripe_payment_sheet_gateway.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_repository.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_sheet_gateway.dart';
import 'package:car_rental_mobile/src/features/profile/application/account_cubit.dart';
import 'package:car_rental_mobile/src/features/profile/application/change_password_cubit.dart';
import 'package:car_rental_mobile/src/features/profile/application/profile_changes.dart';
import 'package:car_rental_mobile/src/features/profile/application/profile_edit_cubit.dart';
import 'package:car_rental_mobile/src/features/profile/data/dio_secure_image_loader.dart';
import 'package:car_rental_mobile/src/features/profile/data/image_picker_avatar_picker.dart';
import 'package:car_rental_mobile/src/features/profile/data/profile_settings_api.dart';
import 'package:car_rental_mobile/src/features/profile/domain/avatar_picker.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_repository.dart';
import 'package:car_rental_mobile/src/features/profile/domain/secure_image_loader.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_detail_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_list_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_request_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rentals_changes.dart';
import 'package:car_rental_mobile/src/features/rentals/data/rental_api.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_repository.dart';
import 'package:car_rental_mobile/src/network/dio_factory.dart';
import 'package:car_rental_mobile/src/network/session_tokens.dart';
import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

final GetIt sl = GetIt.instance;

const _authDio = 'auth';
const _authorizedDio = 'authorized';
const _publicDio = 'public';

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
    ..registerLazySingleton<Dio>(
      () => createDio(baseUri: locator<AppConfig>().apiBaseUri),
      instanceName: _publicDio,
    )
    ..registerLazySingleton<CatalogRepository>(
      () => CatalogApi(dio: locator<Dio>(instanceName: _publicDio)),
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
  registerCatalogFactories(locator);
  registerRentalDependencies(locator);
  registerProfileDependencies(locator);
  registerDamageDependencies(locator);
}

void registerCatalogFactories(GetIt locator) {
  locator
    ..registerFactory<CarListCubit>(
      () => CarListCubit(repository: locator<CatalogRepository>()),
    )
    ..registerFactory<FilterOptionsCubit>(
      () => FilterOptionsCubit(repository: locator<CatalogRepository>()),
    )
    ..registerFactoryParam<CarDetailCubit, int, void>(
      (carId, _) => CarDetailCubit(
        repository: locator<CatalogRepository>(),
        carId: carId,
      ),
    );
}

void registerRentalDependencies(GetIt locator) {
  locator
    ..registerLazySingleton<RentalsChanges>(RentalsChanges.new)
    ..registerLazySingleton<RentalRepository>(
      () => RentalApi(dio: locator<Dio>(instanceName: _authorizedDio)),
    );
  registerPaymentDependencies(locator);
  registerRentalFactories(locator);
}

void registerPaymentDependencies(GetIt locator) {
  locator
    ..registerLazySingleton<PaymentRepository>(
      () => PaymentApi(dio: locator<Dio>(instanceName: _authorizedDio)),
    )
    ..registerLazySingleton<PaymentSheetGateway>(
      () => const StripePaymentSheetGateway(),
    );
  registerPaymentFactories(locator);
}

void registerPaymentFactories(GetIt locator) {
  locator.registerFactoryParam<PayRentalCubit, int, void>(
    (rentalId, _) => PayRentalCubit(
      payments: locator<PaymentRepository>(),
      rentals: locator<RentalRepository>(),
      gateway: locator<PaymentSheetGateway>(),
      changes: locator<RentalsChanges>(),
      rentalId: rentalId,
    ),
  );
}

void registerRentalFactories(GetIt locator) {
  locator
    ..registerFactory<RentalListCubit>(
      () => RentalListCubit(
        repository: locator<RentalRepository>(),
        changes: locator<RentalsChanges>(),
      ),
    )
    ..registerFactoryParam<RentalDetailCubit, int, void>(
      (rentalId, _) => RentalDetailCubit(
        repository: locator<RentalRepository>(),
        payments: locator<PaymentRepository>(),
        changes: locator<RentalsChanges>(),
        rentalId: rentalId,
      ),
    )
    ..registerFactoryParam<RentalRequestCubit, RentalRequestArgs, void>(
      (args, _) => RentalRequestCubit(
        catalog: locator<CatalogRepository>(),
        rentals: locator<RentalRepository>(),
        changes: locator<RentalsChanges>(),
        carId: args.carId,
        start: args.start,
        end: args.end,
      ),
    );
}

void registerProfileDependencies(GetIt locator) {
  locator
    ..registerLazySingleton<ProfileChanges>(ProfileChanges.new)
    ..registerLazySingleton<ProfileRepository>(
      () => ProfileSettingsApi(dio: locator<Dio>(instanceName: _authorizedDio)),
    )
    ..registerLazySingleton<AvatarPicker>(ImagePickerAvatarPicker.new)
    ..registerLazySingleton<SecureImageLoader>(
      () => DioSecureImageLoader(
        authorized: locator<Dio>(instanceName: _authorizedDio),
        plain: locator<Dio>(instanceName: _publicDio),
        apiBase: locator<AppConfig>().apiBaseUri,
      ),
    )
    ..registerFactoryParam<AccountCubit, ProfileDetails, void>(
      (initial, _) => AccountCubit(
        initial: initial,
        repository: locator<ProfileRepository>(),
        changes: locator<ProfileChanges>(),
      ),
    )
    ..registerFactory<ProfileEditCubit>(
      () => ProfileEditCubit(
        repository: locator<ProfileRepository>(),
        picker: locator<AvatarPicker>(),
        changes: locator<ProfileChanges>(),
      ),
    )
    ..registerFactory<ChangePasswordCubit>(
      () => ChangePasswordCubit(
        repository: locator<ProfileRepository>(),
        signOut: locator<SessionCubit>().logout,
        sessionEpoch: () => locator<TokenStore>().epoch,
      ),
    );
}

void registerDamageDependencies(GetIt locator) {
  locator
    ..registerLazySingleton<DamagesChanges>(DamagesChanges.new)
    ..registerLazySingleton<DamageRepository>(
      () => DamageApi(dio: locator<Dio>(instanceName: _authorizedDio)),
    )
    ..registerFactory<DamageListCubit>(
      () => DamageListCubit(
        repository: locator<DamageRepository>(),
        changes: locator<DamagesChanges>(),
      ),
    )
    ..registerFactoryParam<DamageDetailCubit, int, void>(
      (id, _) => DamageDetailCubit(
        repository: locator<DamageRepository>(),
        changes: locator<DamagesChanges>(),
        damageId: id,
      ),
    )
    ..registerFactoryParam<DamageDisputeCubit, int, void>(
      (id, _) => DamageDisputeCubit(
        repository: locator<DamageRepository>(),
        changes: locator<DamagesChanges>(),
        damageId: id,
      ),
    );
}
