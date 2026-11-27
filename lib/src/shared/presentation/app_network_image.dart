import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

const networkImageStallTimeout = Duration(seconds: 20);

int? imageDecodeWidth(BuildContext context, double logicalWidth) {
  if (kIsWeb || !logicalWidth.isFinite || logicalWidth <= 0) return null;
  final ratio = MediaQuery.devicePixelRatioOf(context);
  return (logicalWidth * ratio).ceil().clamp(1, 4096);
}

class AppNetworkImage extends StatefulWidget {
  const AppNetworkImage(
    this.url, {
    required this.loading,
    required this.failed,
    this.fit = BoxFit.cover,
    this.stallTimeout = networkImageStallTimeout,
    super.key,
  });

  final String url;
  final BoxFit fit;
  final WidgetBuilder loading;
  final WidgetBuilder failed;
  final Duration stallTimeout;

  @override
  State<AppNetworkImage> createState() => _AppNetworkImageState();
}

class _AppNetworkImageState extends State<AppNetworkImage> {
  Timer? _timer;
  bool _stalled = false;

  @override
  void initState() {
    super.initState();
    _arm();
  }

  @override
  void didUpdateWidget(AppNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _stalled = false;
      _arm();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _arm() {
    _timer?.cancel();
    _timer = Timer(widget.stallTimeout, () {
      _timer = null;
      if (mounted) setState(() => _stalled = true);
    });
  }

  void _disarm() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  Widget build(BuildContext context) {
    if (_stalled) return widget.failed(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        return Image.network(
          widget.url,
          fit: widget.fit,
          width: double.infinity,
          height: double.infinity,
          cacheWidth: imageDecodeWidth(context, constraints.maxWidth),
          frameBuilder: (context, child, frame, synchronous) {
            if (frame != null || synchronous) {
              _disarm();
              return child;
            }
            return widget.loading(context);
          },
          errorBuilder: (context, error, stackTrace) {
            _disarm();
            return widget.failed(context);
          },
        );
      },
    );
  }
}
