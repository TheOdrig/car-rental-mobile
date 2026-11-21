sealed class CatalogFailure implements Exception {
  const CatalogFailure();
}

final class CatalogNotFoundFailure extends CatalogFailure {
  const CatalogNotFoundFailure();
}

final class CatalogNetworkFailure extends CatalogFailure {
  const CatalogNetworkFailure();
}

final class CatalogUnknownFailure extends CatalogFailure {
  const CatalogUnknownFailure({this.statusCode, this.code});

  final int? statusCode;
  final String? code;
}

final class CatalogValidationFailure extends CatalogFailure {
  const CatalogValidationFailure();
}
