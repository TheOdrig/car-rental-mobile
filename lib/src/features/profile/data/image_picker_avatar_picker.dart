import 'dart:typed_data';

import 'package:car_rental_mobile/src/features/profile/domain/avatar_picker.dart';
import 'package:image_picker/image_picker.dart';

const _headLength = 16;

String? sniffImageMimeType(List<int> head) {
  bool starts(List<int> prefix) {
    if (head.length < prefix.length) return false;
    for (var i = 0; i < prefix.length; i++) {
      if (head[i] != prefix[i]) return false;
    }
    return true;
  }

  if (starts(const [0xff, 0xd8, 0xff])) return 'image/jpeg';
  if (starts(const [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])) {
    return 'image/png';
  }
  if (starts('GIF87a'.codeUnits) || starts('GIF89a'.codeUnits)) {
    return 'image/gif';
  }
  if (head.length >= 12 &&
      String.fromCharCodes(head.sublist(0, 4)) == 'RIFF' &&
      String.fromCharCodes(head.sublist(8, 12)) == 'WEBP') {
    return 'image/webp';
  }
  return null;
}

class ImagePickerAvatarPicker implements AvatarPicker {
  ImagePickerAvatarPicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PickedAvatar?> pick() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      requestFullMetadata: false,
    );
    if (file == null) return null;
    final size = await file.length();
    final head = <int>[];
    await for (final chunk in file.openRead(0, _headLength)) {
      head.addAll(chunk);
      if (head.length >= _headLength) break;
    }
    final mime =
        sniffImageMimeType(head) ?? file.mimeType ?? 'application/octet-stream';
    return PickedAvatar(
      name: file.name,
      mimeType: mime,
      sizeBytes: size,
      read: () async => Uint8List.fromList(await file.readAsBytes()),
    );
  }
}
