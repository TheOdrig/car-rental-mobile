import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damages_copy.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/secure_image.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/secure_image_view.dart';
import 'package:flutter/material.dart';

class DamagePhotoViewer extends StatelessWidget {
  const DamagePhotoViewer({
    required this.photo,
    required this.imageBuilder,
    super.key,
  });

  final DamagePhoto photo;
  final SecureImageBuilder imageBuilder;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        scrolledUnderElevation: 0,
        leading: CloseButton(onPressed: () => Navigator.of(context).maybePop()),
        title: Text(
          photo.fileName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Semantics(
        image: true,
        label: photo.fileName,
        child: InteractiveViewer(
          minScale: 1,
          maxScale: 5,
          child: SizedBox.expand(
            child: SecureImageFit(
              fit: BoxFit.contain,
              fullResolution: true,
              child: Builder(
                builder: (context) => imageBuilder(
                  context,
                  photo.url,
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
  DamagePhoto photo,
  SecureImageBuilder imageBuilder,
) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      settings: const RouteSettings(name: DamagesCopy.openPhoto),
      builder: (_) =>
          DamagePhotoViewer(photo: photo, imageBuilder: imageBuilder),
    ),
  );
}
