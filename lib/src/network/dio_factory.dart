import 'package:car_rental_mobile/src/network/authorized_interceptor.dart';
import 'package:car_rental_mobile/src/network/session_tokens.dart';
import 'package:dio/dio.dart';

Dio createDio({required Uri baseUri}) {
  return Dio(
    BaseOptions(
      baseUrl: baseUri.toString(),
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: const {'Accept': 'application/json'},
    ),
  );
}

Dio createAuthorizedDio({
  required Uri baseUri,
  required TokenStore store,
  required TokenRefresher refresher,
  required SignedOutSignal signedOut,
  DateTime Function()? now,
}) {
  final dio = createDio(baseUri: baseUri);
  dio.interceptors.add(
    AuthorizedInterceptor(
      dio: dio,
      store: store,
      refresher: refresher,
      signedOut: signedOut,
      now: now,
    ),
  );
  return dio;
}
