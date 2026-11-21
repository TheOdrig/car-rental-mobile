import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';
import 'package:meta/meta.dart';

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

enum DisputeIssue { reasonRequired, reasonTooLong, commentsTooLong }

@immutable
class DisputeIssues {
  const DisputeIssues({this.reason, this.comments});

  final DisputeIssue? reason;
  final DisputeIssue? comments;

  bool get isEmpty => reason == null && comments == null;
}

DisputeIssues checkDispute({required String reason, required String comments}) {
  final trimmed = reason.trim();
  return DisputeIssues(
    reason: trimmed.isEmpty
        ? DisputeIssue.reasonRequired
        : trimmed.length > maxDisputeReasonLength
        ? DisputeIssue.reasonTooLong
        : null,
    comments: comments.length > maxDisputeCommentsLength
        ? DisputeIssue.commentsTooLong
        : null,
  );
}
