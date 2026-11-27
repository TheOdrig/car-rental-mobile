import 'package:flutter/material.dart';

const refreshMinimumVisible = Duration(milliseconds: 600);

class RefreshArea extends StatelessWidget {
  const RefreshArea({required this.onRefresh, required this.child, super.key});

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final minimum = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : refreshMinimumVisible;
    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([onRefresh(), Future<void>.delayed(minimum)]);
      },
      child: child,
    );
  }
}
