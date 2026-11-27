import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rentals_copy.dart';
import 'package:car_rental_mobile/src/shared/format.dart';
import 'package:car_rental_mobile/src/shared/presentation/status_badge.dart';
import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

class RentalStatusBadge extends StatelessWidget {
  const RentalStatusBadge({required this.status, super.key});

  final RentalStatus status;

  @override
  Widget build(BuildContext context) {
    return StatusBadge(
      label: RentalsCopy.statusLabel(status),
      tone: switch (status) {
        RentalStatus.requested => BadgeTone.warning,
        RentalStatus.confirmed => BadgeTone.info,
        RentalStatus.inUse => BadgeTone.success,
        RentalStatus.returned => BadgeTone.neutral,
        RentalStatus.cancelled => BadgeTone.danger,
      },
    );
  }
}

class RentalCancellationNotice extends StatelessWidget {
  const RentalCancellationNotice({
    required this.cancelledBy,
    this.reason,
    super.key,
  });

  final CancelledBy? cancelledBy;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final color = tokens.dangerSubtleForeground;
    final text = reason?.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          RentalsCopy.cancelledBy(cancelledBy),
          style: TextStyle(fontWeight: FontWeight.w600, color: color),
        ),
        if (text != null && text.isNotEmpty)
          Text(RentalsCopy.reason(text), style: TextStyle(color: color)),
      ],
    );
  }
}

class RentalPaymentNote extends StatelessWidget {
  const RentalPaymentNote({
    required this.rental,
    this.payEnabled = true,
    this.showState = true,
    super.key,
  });

  final Rental rental;
  final bool payEnabled;
  final bool showState;

  @override
  Widget build(BuildContext context) {
    if (rental.status == RentalStatus.cancelled ||
        rental.status == RentalStatus.requested) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final tokens = theme.extension<AppTokens>()!;
    final stateLabel = switch (rental.paymentStatus) {
      RentalPaymentStatus.captured => RentalsCopy.paymentPaid,
      RentalPaymentStatus.authorized => RentalsCopy.paymentAuthorized,
      _ => null,
    };
    if (stateLabel != null) {
      if (!showState) return const SizedBox.shrink();
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 16,
            color: tokens.successSubtleForeground,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              stateLabel,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: tokens.successSubtleForeground,
              ),
            ),
          ),
        ],
      );
    }
    final due = rental.paymentDueBy;
    if (!payEnabled || rental.status != RentalStatus.confirmed || due == null) {
      return const SizedBox.shrink();
    }
    return Text(
      RentalsCopy.payBy(formatDateTime(due)),
      style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
    );
  }
}
