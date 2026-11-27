import 'package:car_rental_mobile/src/shared/presentation/app_network_image.dart';
import 'package:flutter/material.dart';

class CarImagePlaceholder extends StatelessWidget {
  const CarImagePlaceholder({
    required this.label,
    this.aspectRatio = 16 / 10,
    super.key,
  });

  final String label;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: Semantics(
        label: label,
        image: true,
        child: ExcludeSemantics(
          child: ColoredBox(
            color: scheme.surfaceContainerHighest,
            child: Center(
              child: Icon(
                Icons.directions_car_outlined,
                size: 48,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CarImage extends StatelessWidget {
  const CarImage({
    required this.label,
    this.url,
    this.aspectRatio = 16 / 10,
    super.key,
  });

  final String label;
  final String? url;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    final placeholder = CarImagePlaceholder(
      label: label,
      aspectRatio: aspectRatio,
    );
    final source = url;
    if (source == null || source.isEmpty) return placeholder;
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: Semantics(
        label: label,
        image: true,
        child: ExcludeSemantics(
          child: AppNetworkImage(
            source,
            loading: (context) => placeholder,
            failed: (context) => placeholder,
          ),
        ),
      ),
    );
  }
}
