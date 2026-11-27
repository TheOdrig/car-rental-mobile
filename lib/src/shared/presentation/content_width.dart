import 'dart:math' as math;

import 'package:flutter/widgets.dart';

const maxContentWidth = 640.0;

EdgeInsets centeredPadding(
  BuildContext context, {
  double horizontal = 16,
  double top = 0,
  double bottom = 0,
}) {
  final width = MediaQuery.sizeOf(context).width;
  final side = math.max(horizontal, (width - maxContentWidth) / 2);
  return EdgeInsets.fromLTRB(side, top, side, bottom);
}

class ContentWidth extends StatelessWidget {
  const ContentWidth({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxContentWidth),
        child: child,
      ),
    );
  }
}
