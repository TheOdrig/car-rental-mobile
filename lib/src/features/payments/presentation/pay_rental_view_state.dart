import 'package:flutter/foundation.dart';

enum PayRentalPhase {
  preparing,
  ready,
  processing,
  confirming,
  statusUnreachable,
  authorized,
  failed,
  attemptCancelled,
  blocked,
}

enum PayRentalBlock {
  windowNotOpen,
  deadlinePassed,
  notConfirmed,
  alreadyPaid,
  rentalCancelled,
  notFound,
  unavailable,
  configMissing,
  rateLimited,
}

@immutable
class PayRentalViewState {
  const PayRentalViewState({
    required this.rentalId,
    required this.phase,
    this.amount,
    this.currency,
    this.payBy,
    this.block,
    this.opensOn,
    this.failureReason,
    this.inlineError,
    this.sheetDismissed = false,
    this.sheetOpen = false,
    this.retryAfterSeconds,
  });

  final int rentalId;
  final PayRentalPhase phase;
  final double? amount;
  final String? currency;
  final DateTime? payBy;
  final PayRentalBlock? block;
  final DateTime? opensOn;
  final String? failureReason;
  final String? inlineError;
  final bool sheetDismissed;
  final bool sheetOpen;
  final int? retryAfterSeconds;
}
