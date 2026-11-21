import 'dart:typed_data';

import 'package:car_rental_mobile/src/features/profile/domain/secure_image_loader.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/secure_image.dart';
import 'package:flutter/material.dart';

class SecureImageFit extends InheritedWidget {
  const SecureImageFit({
    required this.fit,
    required super.child,
    this.fullResolution = false,
    super.key,
  });

  final BoxFit fit;
  final bool fullResolution;

  static SecureImageFit? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<SecureImageFit>();
  }

  @override
  bool updateShouldNotify(SecureImageFit oldWidget) =>
      fit != oldWidget.fit || fullResolution != oldWidget.fullResolution;
}

SecureImageBuilder secureImageBuilder(SecureImageLoader loader) {
  return (context, url, placeholders) =>
      SecureImageView(loader: loader, url: url, placeholders: placeholders);
}

class SecureImageView extends StatefulWidget {
  const SecureImageView({
    required this.loader,
    required this.url,
    required this.placeholders,
    super.key,
  });

  final SecureImageLoader loader;
  final String url;
  final SecureImagePlaceholders placeholders;

  @override
  State<SecureImageView> createState() => _SecureImageViewState();
}

class _SecureImageViewState extends State<SecureImageView> {
  late Future<Uint8List> _bytes = widget.loader.load(widget.url);

  @override
  void didUpdateWidget(SecureImageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url || oldWidget.loader != widget.loader) {
      _bytes = widget.loader.load(widget.url);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = SecureImageFit.maybeOf(context);
    final fit = scope?.fit ?? BoxFit.cover;
    final full = scope?.fullResolution ?? false;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final cacheWidth = full || !width.isFinite
            ? null
            : (width * ratio).ceil().clamp(1, 4096);
        return FutureBuilder<Uint8List>(
          future: _bytes,
          builder: (context, snapshot) {
            if (snapshot.hasError) return widget.placeholders.failed(context);
            final data = snapshot.data;
            if (data == null) return widget.placeholders.loading(context);
            return Image.memory(
              data,
              fit: fit,
              width: double.infinity,
              height: double.infinity,
              cacheWidth: cacheWidth,
              gaplessPlayback: true,
              errorBuilder: (context, error, stack) =>
                  widget.placeholders.failed(context),
            );
          },
        );
      },
    );
  }
}
