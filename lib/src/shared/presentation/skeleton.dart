import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({this.width, this.height = 16, super.key});

  final double? width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }
}

class SkeletonFill extends StatelessWidget {
  const SkeletonFill({super.key});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
      ),
    );
  }
}

class SkeletonList extends StatelessWidget {
  const SkeletonList({
    required this.children,
    this.padding = const EdgeInsets.all(16),
    super.key,
  });

  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ListView(padding: padding, children: children);
  }
}

class SkeletonFrame extends StatelessWidget {
  const SkeletonFrame({
    required this.child,
    this.padding = EdgeInsets.zero,
    this.large = false,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = Theme.of(context).extension<AppTokens>()!;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outline),
        borderRadius: BorderRadius.circular(large ? tokens.radiusLg : 8),
      ),
      child: child,
    );
  }
}
