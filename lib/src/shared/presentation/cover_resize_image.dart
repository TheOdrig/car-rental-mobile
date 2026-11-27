import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

const maxCoverDecodeSide = 4096;

ui.TargetImageSize coverTargetSize(
  int intrinsicWidth,
  int intrinsicHeight,
  int boxWidth,
  int boxHeight,
) {
  final widthScale = boxWidth / intrinsicWidth;
  final heightScale = boxHeight / intrinsicHeight;
  if (math.max(widthScale, heightScale) >= 1) {
    return ui.TargetImageSize(width: intrinsicWidth, height: intrinsicHeight);
  }
  if (widthScale >= heightScale) {
    return ui.TargetImageSize(width: boxWidth.clamp(1, maxCoverDecodeSide));
  }
  return ui.TargetImageSize(height: boxHeight.clamp(1, maxCoverDecodeSide));
}

class CoverResizeImageKey {
  const CoverResizeImageKey(this.inner, this.boxWidth, this.boxHeight);

  final Object inner;
  final int boxWidth;
  final int boxHeight;

  @override
  bool operator ==(Object other) =>
      other is CoverResizeImageKey &&
      other.inner == inner &&
      other.boxWidth == boxWidth &&
      other.boxHeight == boxHeight;

  @override
  int get hashCode => Object.hash(inner, boxWidth, boxHeight);
}

class CoverResizeImage extends ImageProvider<CoverResizeImageKey> {
  const CoverResizeImage(
    this.imageProvider, {
    required this.boxWidth,
    required this.boxHeight,
  });

  final ImageProvider<Object> imageProvider;
  final int boxWidth;
  final int boxHeight;

  @override
  bool operator ==(Object other) =>
      other is CoverResizeImage &&
      other.imageProvider == imageProvider &&
      other.boxWidth == boxWidth &&
      other.boxHeight == boxHeight;

  @override
  int get hashCode => Object.hash(imageProvider, boxWidth, boxHeight);

  @override
  Future<CoverResizeImageKey> obtainKey(
    ImageConfiguration configuration,
  ) async {
    final inner = await imageProvider.obtainKey(configuration);
    return CoverResizeImageKey(inner, boxWidth, boxHeight);
  }

  @override
  ImageStreamCompleter loadImage(
    CoverResizeImageKey key,
    ImageDecoderCallback decode,
  ) {
    Future<ui.Codec> decodeCover(
      ui.ImmutableBuffer buffer, {
      ui.TargetImageSizeCallback? getTargetSize,
    }) {
      return decode(
        buffer,
        getTargetSize: (intrinsicWidth, intrinsicHeight) => coverTargetSize(
          intrinsicWidth,
          intrinsicHeight,
          boxWidth,
          boxHeight,
        ),
      );
    }

    final completer = imageProvider.loadImage(key.inner, decodeCover);
    completer.addListener(
      ImageStreamListener(
        (image, synchronousCall) {},
        onError: (error, stackTrace) {
          scheduleMicrotask(() {
            PaintingBinding.instance.imageCache.evict(key);
          });
        },
      ),
    );
    return completer;
  }
}
