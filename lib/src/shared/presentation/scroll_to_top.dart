import 'dart:async';

import 'package:flutter/widgets.dart';

void scrollToTopAfterBuild(BuildContext context, ScrollController controller) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!context.mounted || !controller.hasClients) return;
    if (controller.offset <= 0) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.jumpTo(0);
      return;
    }
    unawaited(
      controller.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      ),
    );
  });
}
