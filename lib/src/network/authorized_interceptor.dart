import 'dart:async';

import 'package:car_rental_mobile/src/network/session_tokens.dart';
import 'package:dio/dio.dart';

const authPathPrefix = '/api/v1/auth/';

bool isAuthPath(RequestOptions options) {
  return options.uri.path.contains(authPathPrefix);
}

class AuthorizedInterceptor extends Interceptor {
  AuthorizedInterceptor({
    required this.dio,
    required this.store,
    required this.refresher,
    required this.signedOut,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  static const _sentTokenKey = 'authorized.sentToken';
  static const _retriedKey = 'authorized.retried';

  final Dio dio;
  final TokenStore store;
  final TokenRefresher refresher;
  final SignedOutSignal signedOut;
  final DateTime Function() _now;

  Future<SessionTokens>? _inFlight;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (isAuthPath(options)) {
      handler.next(options);
      return;
    }
    try {
      var tokens = await store.read();
      if (tokens != null && tokens.isExpired(_now())) {
        tokens = await _refreshSingleFlight(staleAccess: tokens.accessToken);
      }
      if (tokens != null) {
        options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
        options.extra[_sentTokenKey] = tokens.accessToken;
      }
      handler.next(options);
    } on Object catch (error) {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.unknown,
          error: error,
        ),
      );
    }
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final eligible =
        err.response?.statusCode == 401 &&
        !isAuthPath(options) &&
        options.extra[_retriedKey] != true &&
        options.extra[_sentTokenKey] != null;
    if (!eligible) {
      handler.next(err);
      return;
    }
    try {
      await _refreshSingleFlight(
        staleAccess: options.extra[_sentTokenKey] as String,
      );
    } on Object {
      handler.next(err);
      return;
    }
    options.extra[_retriedKey] = true;
    try {
      handler.resolve(await dio.fetch<dynamic>(options));
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  Future<SessionTokens> _refreshSingleFlight({required String staleAccess}) {
    return _inFlight ??= _refresh(staleAccess)
        .whenComplete(() => _inFlight = null);
  }

  Future<SessionTokens> _refresh(String staleAccess) async {
    final current = await store.read();
    if (current == null) throw const RefreshRejectedException();
    if (current.accessToken != staleAccess && !current.isExpired(_now())) {
      return current;
    }
    final SessionTokens renewed;
    try {
      renewed = await refresher.refresh(current.refreshToken);
    } on RefreshRejectedException {
      await store.clear();
      signedOut.emit();
      rethrow;
    }
    await store.write(renewed);
    return renewed;
  }
}
