import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';

const maxDisputeReasonLength = 500;
const maxDisputeCommentsLength = 1000;

bool canDisputeDamage(DamageStatus status) => status == DamageStatus.charged;

bool hasDisputeActivity(DamageReport damage) =>
    (damage.disputeReason?.isNotEmpty ?? false) ||
    (damage.disputeComments?.isNotEmpty ?? false) ||
    damage.disputedAt != null ||
    (damage.resolutionNotes?.isNotEmpty ?? false) ||
    damage.resolvedAt != null ||
    damage.refundAmount != null;
