import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';

abstract final class DamagesCopy {
  static String photoCounter(int index, int total) => '$index of $total';
  static const listTitle = 'Damage Reports';
  static const listDescription =
      'View damage reports associated with your rentals';
  static const emptyTitle = 'No damage reports found';
  static const emptyDescription =
      'Any damages associated with your rentals will appear here';
  static const listErrorTitle = 'Failed to load damages';
  static const listErrorMessage =
      'Please try again later or contact support if the problem persists.';
  static const tryAgain = 'Try again';
  static const unexpectedError = 'An unexpected error occurred';
  static const closePhoto = 'Close photo';
  static const openPhoto = 'Open photo';

  static const detailTitle = 'Damage Report';
  static String reportedOn(String date) => 'Reported on $date';
  static const disputeCharge = 'Dispute Charge';
  static const detailErrorTitle = 'Failed to load the damage report';
  static const detailErrorMessage =
      'Please check your connection and try again.';
  static const notFoundTitle = 'Damage report not found';
  static const notFoundMessage =
      'This damage report does not exist or it belongs to another account.';
  static const goBack = 'Go Back';

  static const damageInformation = 'Damage Information';
  static const status = 'Status';
  static const severity = 'Severity';
  static const category = 'Category';
  static const location = 'Location';
  static const notSpecified = 'Not specified';
  static const description = 'Description';
  static const rentalDetails = 'Rental Details';
  static const vehicle = 'Vehicle';
  static const rental = 'Rental';
  static const costDetails = 'Cost Details';
  static const repairCost = 'Repair Cost';
  static const yourLiability = 'Your Liability';
  static const insuranceCoverage = 'Insurance Coverage';
  static const yes = 'Yes';
  static const no = 'No';
  static const assessedOn = 'Assessed On';
  static const disputeOpenTitle = 'Your dispute';
  static const disputeResolvedTitle = 'How your dispute ended';
  static const disputedOn = 'Disputed on';
  static const originalLiability = 'Original liability';
  static const finalLiability = 'Final liability';
  static const refunded = 'Refunded to you';
  static const resolvedOn = 'Resolved on';
  static const yourReason = 'Your reason';
  static const yourComments = 'Your comments';
  static const teamNotes = 'Notes from our team';
  static const photos = 'Photos';

  static const disputeScreenTitle = 'Dispute Damage Charge';
  static const disputeDescription =
      'If you believe this damage charge is incorrect, please provide your '
      'reason for disputing it. Our team will review your dispute and respond '
      'within 3-5 business days.';
  static const reasonLabel = 'Reason for Dispute *';
  static const reasonPlaceholder =
      'Explain why you are disputing this charge...';
  static const commentsLabel = 'Additional Comments (Optional)';
  static const commentsPlaceholder =
      'Any additional information that might help...';
  static const cancel = 'Cancel';
  static const submit = 'Submit Dispute';
  static const submitting = 'Submitting...';
  static const reasonRequired = 'Reason is required';
  static const reasonTooLong = 'Reason cannot exceed 500 characters';
  static const commentsTooLong = 'Comments cannot exceed 1000 characters';
  static const disputeSubmitted = 'Dispute submitted successfully';
  static const disputeFailed = 'Failed to submit dispute';

  static String statusLabel(DamageStatus status) => switch (status) {
    DamageStatus.reported => 'Reported',
    DamageStatus.underAssessment => 'Under Assessment',
    DamageStatus.assessed => 'Assessed',
    DamageStatus.charged => 'Charged',
    DamageStatus.disputed => 'Disputed',
    DamageStatus.resolved => 'Resolved',
  };

  static String severityLabel(DamageSeverity? severity) => switch (severity) {
    DamageSeverity.minor => 'Minor',
    DamageSeverity.moderate => 'Moderate',
    DamageSeverity.major => 'Major',
    DamageSeverity.totalLoss => 'Total Loss',
    null => 'Not assessed',
  };

  static String categoryLabel(DamageCategory category) => switch (category) {
    DamageCategory.scratch => 'Scratch',
    DamageCategory.dent => 'Dent',
    DamageCategory.glassDamage => 'Glass Damage',
    DamageCategory.tireDamage => 'Tire Damage',
    DamageCategory.interiorDamage => 'Interior Damage',
    DamageCategory.mechanicalDamage => 'Mechanical Damage',
  };
}

abstract final class DamagesProposedCopy {
  static const backToReport = 'Back to damage report';
}
