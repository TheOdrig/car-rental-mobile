import 'dart:async';

import 'package:flutter/widgets.dart';

const quietRefreshInterval = Duration(seconds: 30);

class PeriodicRefresh extends StatefulWidget {
  const PeriodicRefresh({
    required this.active,
    required this.onTick,
    required this.child,
    this.interval = quietRefreshInterval,
    super.key,
  });

  final bool active;
  final VoidCallback onTick;
  final Widget child;
  final Duration interval;

  @override
  State<PeriodicRefresh> createState() => _PeriodicRefreshState();
}

class _PeriodicRefreshState extends State<PeriodicRefresh> {
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  bool _visible = true;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => _setForeground(true),
      onInactive: () => _setForeground(false),
      onHide: () => _setForeground(false),
      onPause: () => _setForeground(false),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible =
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.isCurrentOf(context) ?? true);
    _sync();
  }

  @override
  void didUpdateWidget(PeriodicRefresh oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _timer?.cancel();
    super.dispose();
  }

  void _setForeground(bool value) {
    _foreground = value;
    _sync();
  }

  void _sync() {
    final running = widget.active && _visible && _foreground;
    if (!running) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    _timer ??= Timer.periodic(widget.interval, (_) => widget.onTick());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
