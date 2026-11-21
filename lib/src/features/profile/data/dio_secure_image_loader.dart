import 'dart:typed_data';

import 'package:car_rental_mobile/src/features/profile/domain/secure_image_loader.dart';
import 'package:dio/dio.dart';

const _isRelease = bool.fromEnvironment('dart.vm.product');
const _filesPrefix = '/api/v1/files/';

bool _sameOrigin(Uri a, Uri b) {
  return a.scheme == b.scheme && a.host == b.host && a.port == b.port;
}

class DioSecureImageLoader implements SecureImageLoader {
  DioSecureImageLoader({
    required this._authorized,
    required this._plain,
    required this._apiBase,
    this.allowCleartext = !_isRelease,
  });

  final Dio _authorized;
  final Dio _plain;
  final Uri _apiBase;
  final bool allowCleartext;

  @override
  Future<Uint8List> load(String url) async {
    final parsed = Uri.tryParse(url.trim());
    if (parsed == null) throw const SecureImageException();
    final uri = _apiBase.resolveUri(parsed);
    final schemeAllowed =
        uri.scheme == 'https' || (allowCleartext && uri.scheme == 'http');
    if (!schemeAllowed || !uri.hasAuthority) {
      throw const SecureImageException();
    }
    final protected =
        _sameOrigin(uri, _apiBase) && uri.path.startsWith(_filesPrefix);
    final dio = protected ? _authorized : _plain;
    try {
      final response = await dio.getUri<List<int>>(
        uri,
        options: Options(
          responseType: ResponseType.bytes,
          headers: const {'Accept': 'image/*'},
        ),
      );
      final type = response.headers.value(Headers.contentTypeHeader);
      final data = response.data;
      if (data == null ||
          data.isEmpty ||
          (type != null && !type.toLowerCase().startsWith('image/'))) {
        throw SecureImageException(response.statusCode);
      }
      return data is Uint8List ? data : Uint8List.fromList(data);
    } on DioException catch (error) {
      throw SecureImageException(error.response?.statusCode);
    }
  }
}
