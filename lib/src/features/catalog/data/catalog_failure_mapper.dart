import 'package:car_rental_mobile/src/features/catalog/domain/catalog_failure.dart';
import 'package:dio/dio.dart';

CatalogFailure mapCatalogException(DioException exception) {
  final inner = exception.error;
  if (inner is CatalogFailure) return inner;
  return switch (exception.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.transformTimeout ||
    DioExceptionType.connectionError => const CatalogNetworkFailure(),
    DioExceptionType.badResponse when exception.response != null =>
      _mapResponse(exception.response!),
    DioExceptionType.badResponse ||
    DioExceptionType.badCertificate ||
    DioExceptionType.cancel ||
    DioExceptionType.unknown => const CatalogUnknownFailure(),
  };
}

CatalogFailure _mapResponse(Response<dynamic> response) {
  final status = response.statusCode ?? 0;
  final data = response.data;
  final code = data is Map<String, dynamic> ? data['code'] : null;
  if (status == 404) return const CatalogNotFoundFailure();
  if (status == 400) return const CatalogValidationFailure();
  return CatalogUnknownFailure(
    statusCode: status,
    code: code is String ? code : null,
  );
}
