import 'dart:typed_data';

abstract interface class SecureImageLoader {
  Future<Uint8List> load(String url);
}

final class SecureImageException implements Exception {
  const SecureImageException([this.statusCode]);

  final int? statusCode;

  @override
  String toString() => 'SecureImageException($statusCode)';
}
