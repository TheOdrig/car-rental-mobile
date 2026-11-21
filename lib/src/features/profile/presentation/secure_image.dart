import 'package:flutter/material.dart';

class SecureImagePlaceholders {
  const SecureImagePlaceholders();

  Widget loading(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }

  Widget failed(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.broken_image_outlined,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

typedef SecureImageBuilder = Widget Function(
  BuildContext context,
  String url,
  SecureImagePlaceholders placeholders,
);
