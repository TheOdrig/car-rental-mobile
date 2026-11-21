import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:car_rental_mobile/src/features/profile/domain/secure_image_loader.dart';

final Uint8List tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

class FakeSecureImageLoader implements SecureImageLoader {
  Future<Uint8List> Function(String url)? onLoad;
  final List<String> loads = [];

  @override
  Future<Uint8List> load(String url) {
    loads.add(url);
    final handler = onLoad;
    return handler == null ? Future.value(tinyPng) : handler(url);
  }
}
