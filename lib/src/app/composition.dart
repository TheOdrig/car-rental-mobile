import 'package:car_rental_mobile/src/app/app_config.dart';
import 'package:car_rental_mobile/src/network/dio_factory.dart';
import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

final GetIt sl = GetIt.instance;

void registerDependencies(GetIt locator, {required AppConfig config}) {
  locator
    ..registerSingleton<AppConfig>(config)
    ..registerLazySingleton<Dio>(
      () => createDio(baseUri: locator<AppConfig>().apiBaseUri),
    );
}
