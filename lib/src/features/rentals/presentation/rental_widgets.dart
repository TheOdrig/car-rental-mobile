import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_format.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rentals_copy.dart';
import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

class RentalStatusBadge extends StatelessWidget {
  const RentalStatusBadge({required this.status, super.key});

  final RentalStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    final (background, foreground) = switch (status) {
      RentalStatus.requested => (
        tokens.warningSubtle,
        tokens.warningSubtleForeground,
      ),
      RentalStatus.confirmed => (
        tokens.primarySubtle,
        tokens.primarySubtleForeground,
      ),
      RentalStatus.inUse => (
        tokens.successSubtle,
        tokens.successSubtleForeground,
      ),
      RentalStatus.returned => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
      RentalStatus.cancelled => (
        tokens.dangerSubtle,
        tokens.dangerSubtleForeground,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        RentalsCopy.statusLabel(status),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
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

class SectionCard extends StatelessWidget {
  const SectionCard({
    required this.title,
    required this.children,
    this.icon,
    super.key,
  });

  final String title;
  final List<Widget> children;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline),
        borderRadius: BorderRadius.circular(tokens.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: scheme.onSurface),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class ErrorBanner extends StatelessWidget {
  const ErrorBanner({required this.message, this.title, super.key});

  final String message;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final color = tokens.dangerSubtleForeground;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: tokens.dangerSubtle,
          border: Border.all(color: color.withValues(alpha: 0.3)),
          borderRadius: BorderRadius.circular(tokens.radiusMd),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, size: 20, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null)
                    Text(
                      title!,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  Text(message, style: TextStyle(color: color)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LabeledRow extends StatelessWidget {
  const LabeledRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.bold = false,
    super.key,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: bold ? scheme.onSurface : scheme.onSurfaceVariant,
              fontWeight: bold ? FontWeight.w700 : null,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              fontSize: bold ? 18 : null,
              color: valueColor ?? scheme.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
