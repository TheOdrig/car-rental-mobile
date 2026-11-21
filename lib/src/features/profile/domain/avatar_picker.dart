import 'dart:typed_data';

import 'package:meta/meta.dart';

@immutable
final class PickedAvatar {
  const PickedAvatar({
    required this.name,
    required this.mimeType,
    required this.sizeBytes,
    required this.read,
  });

  final String name;
  final String mimeType;
  final int sizeBytes;
  final Future<Uint8List> Function() read;
}

abstract interface class AvatarPicker {
  Future<PickedAvatar?> pick();
}
