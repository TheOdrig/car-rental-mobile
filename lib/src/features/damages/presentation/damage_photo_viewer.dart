import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damages_copy.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/secure_image.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/secure_image_view.dart';
import 'package:flutter/material.dart';

const damagePhotoDoubleTapScale = 2.5;

class DamagePhotoViewer extends StatefulWidget {
  const DamagePhotoViewer({
    required this.photos,
    required this.imageBuilder,
    this.initialIndex = 0,
    super.key,
  });

  final List<DamagePhoto> photos;
  final SecureImageBuilder imageBuilder;
  final int initialIndex;

  @override
  State<DamagePhotoViewer> createState() => _DamagePhotoViewerState();
}

class _DamagePhotoViewerState extends State<DamagePhotoViewer> {
  late final PageController _pages = PageController(
    initialPage: widget.initialIndex,
  );
  late int _index = widget.initialIndex;
  bool _zoomed = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    final many = photos.length > 1;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        scrolledUnderElevation: 0,
        leading: CloseButton(onPressed: () => Navigator.of(context).maybePop()),
        title: Text(
          photos[_index].fileName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (many)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Text(
                  DamagesCopy.photoCounter(_index + 1, photos.length),
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
        ],
      ),
      body: PageView.builder(
        controller: _pages,
        physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
        itemCount: photos.length,
        onPageChanged: (value) => setState(() {
          _index = value;
          _zoomed = false;
        }),
        itemBuilder: (context, index) => _ZoomablePhoto(
          key: ValueKey(photos[index].url),
          photo: photos[index],
          imageBuilder: widget.imageBuilder,
          onZoomChanged: (zoomed) {
            if (index == _index && zoomed != _zoomed) {
              setState(() => _zoomed = zoomed);
            }
          },
        ),
      ),
    );
  }
}

class _ZoomablePhoto extends StatefulWidget {
  const _ZoomablePhoto({
    required this.photo,
    required this.imageBuilder,
    required this.onZoomChanged,
    super.key,
  });

  final DamagePhoto photo;
  final SecureImageBuilder imageBuilder;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<_ZoomablePhoto>
    with SingleTickerProviderStateMixin {
  final TransformationController _controller = TransformationController();
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  );
  Offset _tap = Offset.zero;
  Animation<Matrix4>? _running;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_notify);
  }

  @override
  void dispose() {
    _controller.removeListener(_notify);
    _animation.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _notify() {
    widget.onZoomChanged(_controller.value.getMaxScaleOnAxis() > 1.01);
  }

  void _toggleZoom() {
    final zoomed = _controller.value.getMaxScaleOnAxis() > 1.01;
    final Matrix4 target;
    if (zoomed) {
      target = Matrix4.identity();
    } else {
      final scale = damagePhotoDoubleTapScale;
      target = Matrix4.identity()
        ..translateByDouble(
          -_tap.dx * (scale - 1),
          -_tap.dy * (scale - 1),
          0,
          1,
        )
        ..scaleByDouble(scale, scale, 1, 1);
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = target;
      return;
    }
    _running?.removeListener(_tick);
    _running = Matrix4Tween(begin: _controller.value, end: target).animate(
      CurvedAnimation(parent: _animation, curve: Curves.easeOut),
    )..addListener(_tick);
    _animation.forward(from: 0);
  }

  void _tick() {
    final value = _running?.value;
    if (value != null) _controller.value = value;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: widget.photo.fileName,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTapDown: (details) => _tap = details.localPosition,
        onDoubleTap: _toggleZoom,
        child: InteractiveViewer(
          transformationController: _controller,
          minScale: 1,
          maxScale: 5,
          child: SizedBox.expand(
            child: SecureImageFit(
              fit: BoxFit.contain,
              fullResolution: true,
              child: Builder(
                builder: (context) => widget.imageBuilder(
                  context,
                  widget.photo.url,
                  const SecureImagePlaceholders(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> openDamagePhoto(
  BuildContext context,
  List<DamagePhoto> photos,
  DamagePhoto photo,
  SecureImageBuilder imageBuilder,
) {
  final index = photos.indexOf(photo);
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      settings: const RouteSettings(name: DamagesCopy.openPhoto),
      builder: (_) => DamagePhotoViewer(
        photos: photos,
        initialIndex: index < 0 ? 0 : index,
        imageBuilder: imageBuilder,
      ),
    ),
  );
}
