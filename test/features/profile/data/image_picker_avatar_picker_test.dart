import 'package:car_rental_mobile/src/features/profile/data/image_picker_avatar_picker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('D-27 sniffImageMimeType', () {
    test('recognises the four allowed types by their first bytes', () {
      expect(sniffImageMimeType([0xff, 0xd8, 0xff, 0xe0, 0, 0]), 'image/jpeg');
      expect(
        sniffImageMimeType([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0]),
        'image/png',
      );
      expect(sniffImageMimeType('GIF89a'.codeUnits), 'image/gif');
      expect(sniffImageMimeType('GIF87a'.codeUnits), 'image/gif');
      expect(
        sniffImageMimeType([
          ...'RIFF'.codeUnits,
          1,
          2,
          3,
          4,
          ...'WEBP'.codeUnits,
        ]),
        'image/webp',
      );
    });

    test('does not call anything else an image', () {
      expect(sniffImageMimeType('%PDF-1.7'.codeUnits), isNull);
      expect(
        sniffImageMimeType([0, 0, 0, 0x18, ...'ftypheic'.codeUnits]),
        isNull,
      );
      expect(sniffImageMimeType(const []), isNull);
      expect(sniffImageMimeType([0xff, 0xd8]), isNull);
      expect(
        sniffImageMimeType([
          ...'RIFF'.codeUnits,
          1,
          2,
          3,
          4,
          ...'WAVE'.codeUnits,
        ]),
        isNull,
      );
    });
  });
}
