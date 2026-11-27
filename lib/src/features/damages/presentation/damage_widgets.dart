import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damages_copy.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/secure_image.dart';
import 'package:car_rental_mobile/src/shared/presentation/status_badge.dart';
import 'package:flutter/material.dart';

BadgeTone damageStatusTone(DamageStatus status) => switch (status) {
  DamageStatus.reported => BadgeTone.warning,
  DamageStatus.underAssessment => BadgeTone.info,
  DamageStatus.assessed => BadgeTone.info,
  DamageStatus.charged => BadgeTone.success,
  DamageStatus.disputed => BadgeTone.danger,
  DamageStatus.resolved => BadgeTone.neutral,
};

BadgeTone damageSeverityTone(DamageSeverity? severity) => switch (severity) {
  DamageSeverity.minor => BadgeTone.success,
  DamageSeverity.moderate => BadgeTone.warning,
  DamageSeverity.major => BadgeTone.danger,
  DamageSeverity.totalLoss => BadgeTone.danger,
  null => BadgeTone.neutral,
};

String damageVehicleLabel(DamageReport damage) {
  final car = damage.car;
  final name = [
    car?.brand,
    car?.model,
  ].where((part) => part != null && part.isNotEmpty).join(' ');
  final plate = (car?.licensePlate?.isNotEmpty ?? false)
      ? car!.licensePlate!
      : damage.carLicensePlate;
  return name.isEmpty ? plate : '$name ($plate)';
}

class DamageStatusBadge extends StatelessWidget {
  const DamageStatusBadge({required this.status, super.key});

  final DamageStatus status;

  @override
  Widget build(BuildContext context) => StatusBadge(
    label: DamagesCopy.statusLabel(status),
    tone: damageStatusTone(status),
  );
}

class DamageSeverityBadge extends StatelessWidget {
  const DamageSeverityBadge({required this.severity, super.key});

  final DamageSeverity? severity;

  @override
  Widget build(BuildContext context) => StatusBadge(
    label: DamagesCopy.severityLabel(severity),
    tone: damageSeverityTone(severity),
  );
}

class DamagePhotoTile extends StatelessWidget {
  const DamagePhotoTile({
    required this.photo,
    required this.imageBuilder,
    this.onTap,
    super.key,
  });

  final DamagePhoto photo;
  final SecureImageBuilder imageBuilder;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final image = ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: imageBuilder(context, photo.url, const SecureImagePlaceholders()),
    );
    return AspectRatio(
      aspectRatio: 1,
      child: Semantics(
        image: true,
        button: onTap != null,
        label: photo.fileName,
        onTap: onTap,
        child: ExcludeSemantics(
          child: onTap == null
              ? image
              : GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTap,
                  child: image,
                ),
        ),
      ),
    );
  }
}
