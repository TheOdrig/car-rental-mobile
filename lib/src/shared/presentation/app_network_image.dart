import 'dart:async';

import 'package:car_rental_mobile/src/shared/presentation/cover_resize_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

const networkImageStallTimeout = Duration(seconds: 20);
const networkImageRetryDelay = Duration(seconds: 10);
const networkImageMaxRetryDelay = Duration(minutes: 2);

int? imageDecodePixels(BuildContext context, double logical) {
  if (kIsWeb || !logical.isFinite || logical <= 0) return null;
  final ratio = MediaQuery.devicePixelRatioOf(context);
  return (logical * ratio).ceil().clamp(1, maxCoverDecodeSide);
}

typedef NetworkImageProviderBuilder = ImageProvider<Object> Function(
  String url,
);

ImageProvider<Object> _defaultProvider(String url) => NetworkImage(url);

class AppNetworkImage extends StatefulWidget {
  const AppNetworkImage(
    this.url, {
    required this.loading,
    required this.failed,
    this.fit = BoxFit.cover,
    this.stallTimeout = networkImageStallTimeout,
    this.retryDelay = networkImageRetryDelay,
    this.providerBuilder = _defaultProvider,
    super.key,
  });

  final String url;
  final BoxFit fit;
  final WidgetBuilder loading;
  final WidgetBuilder failed;
  final Duration stallTimeout;
  final Duration retryDelay;
  final NetworkImageProviderBuilder providerBuilder;

  @override
  State<AppNetworkImage> createState() => _AppNetworkImageState();
}

class _AppNetworkImageState extends State<AppNetworkImage> {
  Timer? _stallTimer;
  Timer? _retryTimer;
  ImageProvider? _provider;
  bool _stalled = false;
  int _attempt = 0;
  int _retries = 0;

  @override
  void dispose() {
    _stallTimer?.cancel();
    _retryTimer?.cancel();
    super.dispose();
  }

  void _arm() {
    _stallTimer?.cancel();
    _stallTimer = Timer(widget.stallTimeout, _onStall);
  }

  void _disarm() {
    _stallTimer?.cancel();
    _stallTimer = null;
  }

  void _onStall() {
    _stallTimer = null;
    if (!mounted) return;
    final factor = 1 << _retries.clamp(0, 10);
    final delay = widget.retryDelay * factor;
    _retries++;
    _retryTimer?.cancel();
    _retryTimer = Timer(
      delay > networkImageMaxRetryDelay ? networkImageMaxRetryDelay : delay,
      _retry,
    );
    setState(() => _stalled = true);
  }

  void _retry() {
    _retryTimer = null;
    if (!mounted) return;
    final provider = _provider;
    if (provider != null) unawaited(provider.evict());
    setState(() {
      _stalled = false;
      _attempt++;
    });
    _arm();
  }

  ImageProvider _providerFor(BuildContext context, BoxConstraints box) {
    final base = widget.providerBuilder(widget.url);
    final width = imageDecodePixels(context, box.maxWidth);
    final height = imageDecodePixels(context, box.maxHeight);
    if (width == null || height == null || widget.fit != BoxFit.cover) {
      return base;
    }
    return CoverResizeImage(base, boxWidth: width, boxHeight: height);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final provider = _providerFor(context, constraints);
        if (provider != _provider) {
          _provider = provider;
          _retryTimer?.cancel();
          _retryTimer = null;
          _stalled = false;
          _retries = 0;
          _arm();
        }
        if (_stalled) return widget.failed(context);
        return Image(
          key: ValueKey(_attempt),
          image: provider,
          fit: widget.fit,
          width: double.infinity,
          height: double.infinity,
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
