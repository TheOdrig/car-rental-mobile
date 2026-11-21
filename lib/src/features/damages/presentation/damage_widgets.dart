import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damages_copy.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/secure_image.dart';
import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

enum DamageTone { warning, info, success, danger, neutral }

DamageTone damageStatusTone(DamageStatus status) => switch (status) {
  DamageStatus.reported => DamageTone.warning,
  DamageStatus.underAssessment => DamageTone.info,
  DamageStatus.assessed => DamageTone.info,
  DamageStatus.charged => DamageTone.success,
  DamageStatus.disputed => DamageTone.danger,
  DamageStatus.resolved => DamageTone.neutral,
};

DamageTone damageSeverityTone(DamageSeverity? severity) => switch (severity) {
  DamageSeverity.minor => DamageTone.success,
  DamageSeverity.moderate => DamageTone.warning,
  DamageSeverity.major => DamageTone.danger,
  DamageSeverity.totalLoss => DamageTone.danger,
  null => DamageTone.neutral,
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

class DamageBadge extends StatelessWidget {
  const DamageBadge({required this.label, required this.tone, super.key});

  final String label;
  final DamageTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    final (background, foreground) = switch (tone) {
      DamageTone.warning => (
        tokens.warningSubtle,
        tokens.warningSubtleForeground,
      ),
      DamageTone.info => (tokens.primarySubtle, tokens.primarySubtleForeground),
      DamageTone.success => (
        tokens.successSubtle,
        tokens.successSubtleForeground,
      ),
      DamageTone.danger => (tokens.dangerSubtle, tokens.dangerSubtleForeground),
      DamageTone.neutral => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}

class DamageStatusBadge extends StatelessWidget {
  const DamageStatusBadge({required this.status, super.key});

  final DamageStatus status;

  @override
  Widget build(BuildContext context) => DamageBadge(
    label: DamagesCopy.statusLabel(status),
    tone: damageStatusTone(status),
  );
}

class DamageSeverityBadge extends StatelessWidget {
  const DamageSeverityBadge({required this.severity, super.key});

  final DamageSeverity? severity;

  @override
  Widget build(BuildContext context) => DamageBadge(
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
