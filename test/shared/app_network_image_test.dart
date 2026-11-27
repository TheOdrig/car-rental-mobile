import 'dart:async';
import 'dart:ui' as ui;

import 'package:car_rental_mobile/src/shared/presentation/app_network_image.dart';
import 'package:car_rental_mobile/src/shared/presentation/cover_resize_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Probe extends ImageProvider<_Probe> {
  _Probe(this.url, this.hub);

  final String url;
  final _Hub hub;

  @override
  Future<_Probe> obtainKey(ImageConfiguration configuration) =>
      Future.value(this);

  @override
  ImageStreamCompleter loadImage(_Probe key, ImageDecoderCallback decode) {
    hub.loads++;
    final handler = hub.onLoad;
    return OneFrameImageStreamCompleter(
      handler == null ? Completer<ImageInfo>().future : handler(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _Probe && other.url == url && other.hub == hub;

  @override
  int get hashCode => Object.hash(url, hub);
}

class _Hub {
  int loads = 0;
  Future<ImageInfo> Function()? onLoad;
}

Future<void> _pump(
  WidgetTester tester,
  _Hub hub, {
  double width = 100,
  String url = 'a',
}) async {
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: SizedBox(
          width: width,
          height: 60,
          child: AppNetworkImage(
            url,
            loading: (_) => const Text('loading'),
            failed: (_) => const Text('failed'),
            stallTimeout: const Duration(seconds: 20),
            retryDelay: const Duration(seconds: 10),
            providerBuilder: (url) => _Probe(url, hub),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUp(() => PaintingBinding.instance.imageCache.clear());

  group('coverTargetSize', () {
    test('a wide image in a tall box is bound by the box height', () {
      final size = coverTargetSize(4000, 2000, 300, 600);
      expect(size.height, 600);
      expect(size.width, isNull);
    });

    test('a tall image in a wide box is bound by the box width', () {
      final size = coverTargetSize(2000, 4000, 600, 300);
      expect(size.width, 600);
      expect(size.height, isNull);
    });

    test('the decoded image always covers both box dimensions', () {
      for (final (iw, ih, bw, bh) in [
        (4000, 2000, 300, 600),
        (2000, 4000, 600, 300),
        (4000, 3000, 640, 400),
        (4000, 2250, 1080, 1920),
      ]) {
        final size = coverTargetSize(iw, ih, bw, bh);
        final scale = size.width != null ? size.width! / iw : size.height! / ih;
        expect(iw * scale, greaterThanOrEqualTo(bw - 0.001));
        expect(ih * scale, greaterThanOrEqualTo(bh - 0.001));
      }
    });

    test('a source smaller than the box is not upscaled', () {
      final size = coverTargetSize(200, 100, 600, 400);
      expect(size.width, 200);
      expect(size.height, 100);
    });
  });

  group('AppNetworkImage stall handling', () {
    testWidgets('a changed decode size re-arms the stall timer', (
      tester,
    ) async {
      final hub = _Hub();
      await _pump(tester, hub, width: 100);
      await tester.pump(const Duration(seconds: 15));
      expect(find.text('loading'), findsOneWidget);

      await _pump(tester, hub, width: 140);
      await tester.pump(const Duration(seconds: 15));
      expect(find.text('loading'), findsOneWidget);
      expect(find.text('failed'), findsNothing);

      await tester.pump(const Duration(seconds: 6));
      expect(find.text('failed'), findsOneWidget);
    });

    testWidgets('a changed url re-arms the stall timer', (tester) async {
      final hub = _Hub();
      await _pump(tester, hub, url: 'a');
      await tester.pump(const Duration(seconds: 15));
      await _pump(tester, hub, url: 'b');
      await tester.pump(const Duration(seconds: 15));
      expect(find.text('failed'), findsNothing);
    });

    testWidgets('a stalled image retries after the backoff and can succeed', (
      tester,
    ) async {
      final hub = _Hub();
      await _pump(tester, hub);
      await tester.pump(const Duration(seconds: 21));
      expect(find.text('failed'), findsOneWidget);
      expect(hub.loads, 1);

      final image = await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        ui.Canvas(recorder).drawRect(
          const ui.Rect.fromLTWH(0, 0, 4, 4),
          ui.Paint()..color = const Color(0xFF00AA00),
        );
        return recorder.endRecording().toImage(4, 4);
      });
      hub.onLoad = () async => ImageInfo(image: image!);

      await tester.pump(const Duration(seconds: 11));
      await tester.pump();
      await tester.pump();

      expect(hub.loads, 2);
      expect(find.text('failed'), findsNothing);
      expect(find.text('loading'), findsNothing);
      expect(find.byType(RawImage), findsOneWidget);
    });

    testWidgets('a retry that stalls again backs off further', (tester) async {
      final hub = _Hub();
      await _pump(tester, hub);
      await tester.pump(const Duration(seconds: 21));
      await tester.pump(const Duration(seconds: 11));
      expect(hub.loads, 2);
      await tester.pump(const Duration(seconds: 21));
      expect(find.text('failed'), findsOneWidget);

      await tester.pump(const Duration(seconds: 15));
      expect(hub.loads, 2);
      expect(find.text('failed'), findsOneWidget);

      await tester.pump(const Duration(seconds: 6));
      expect(hub.loads, 3);
    });

    testWidgets('disposing cancels pending timers', (tester) async {
      final hub = _Hub();
      await _pump(tester, hub);
      await tester.pump(const Duration(seconds: 21));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 5));
      expect(hub.loads, 1);
    });
  });
}
