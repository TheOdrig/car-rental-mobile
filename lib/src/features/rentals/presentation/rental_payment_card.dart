import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_payment_copy.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_widgets.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rentals_copy.dart';
import 'package:car_rental_mobile/src/shared/format.dart';
import 'package:car_rental_mobile/src/shared/presentation/notice_banner.dart';
import 'package:car_rental_mobile/src/shared/presentation/section_card.dart';
import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

enum RentalPaymentLoad { loading, loaded, notStarted, failed }

@immutable
class RentalPaymentSummaryView {
  const RentalPaymentSummaryView({
    required this.status,
    required this.amount,
    required this.currency,
    this.refundedAmount,
    this.failureReason,
  });

  final RentalPaymentStatus status;
  final double amount;
  final String currency;
  final double? refundedAmount;
  final String? failureReason;

  bool get neverCharged =>
      status == RentalPaymentStatus.cancelled && (refundedAmount ?? 0) == 0;
}

@immutable
class RentalPaymentInfo {
  const RentalPaymentInfo({this.load = RentalPaymentLoad.loaded, this.summary});

  final RentalPaymentLoad load;
  final RentalPaymentSummaryView? summary;
}

String paymentStatusLabel(RentalPaymentStatus status) => switch (status) {
  RentalPaymentStatus.pending => RentalPaymentsCopy.awaitingPayment,
  RentalPaymentStatus.authorized => RentalPaymentsCopy.authorized,
  RentalPaymentStatus.captured => RentalPaymentsCopy.paid,
  RentalPaymentStatus.failed => RentalPaymentsCopy.failed,
  RentalPaymentStatus.refunded => RentalPaymentsCopy.refunded,
  RentalPaymentStatus.cancelled => RentalPaymentsCopy.cancelled,
};

bool isPayablePaymentStatus(RentalPaymentStatus? status) =>
    status == null ||
    status == RentalPaymentStatus.pending ||
    status == RentalPaymentStatus.failed ||
    status == RentalPaymentStatus.cancelled;

class PaymentStatusBadge extends StatelessWidget {
  const PaymentStatusBadge({required this.status, super.key});

  final RentalPaymentStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final (background, foreground) = switch (status) {
      RentalPaymentStatus.pending => (
        tokens.warningSubtle,
        tokens.warningSubtleForeground,
      ),
      RentalPaymentStatus.authorized => (
        tokens.primarySubtle,
        tokens.primarySubtleForeground,
      ),
      RentalPaymentStatus.captured => (
        tokens.successSubtle,
        tokens.successSubtleForeground,
      ),
      RentalPaymentStatus.failed => (
        tokens.dangerSubtle,
        tokens.dangerSubtleForeground,
      ),
      RentalPaymentStatus.refunded || RentalPaymentStatus.cancelled => (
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
        paymentStatusLabel(status),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}

class RentalPaymentStatusCard extends StatelessWidget {
  const RentalPaymentStatusCard({
    required this.rental,
    required this.today,
    required this.info,
    required this.payEnabled,
    required this.onPay,
    super.key,
  });

  final Rental rental;
  final DateTime today;
  final RentalPaymentInfo info;
  final bool payEnabled;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final summary = info.summary;
    final children = <Widget>[];
    switch (info.load) {
      case RentalPaymentLoad.loading:
        children.add(
          Container(
            height: 40,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        );
      case RentalPaymentLoad.failed:
        children.add(
          const NoticeBanner.error(message: RentalPaymentsCopy.loadFailed),
        );
      case RentalPaymentLoad.notStarted:
        children.add(
          Text(
            RentalPaymentsCopy.notStarted,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        );
      case RentalPaymentLoad.loaded:
        if (summary != null) children.add(_Rows(summary: summary));
    }
    final note = RentalPaymentNote(
      rental: rental,
      payEnabled: payEnabled,
      showState: false,
    );
    final secured = rental.isPaymentSecured;
    final due = rental.paymentDueBy;
    final showsPayBy =
        payEnabled &&
        rental.status == RentalStatus.confirmed &&
        !secured &&
        due != null;
    if (showsPayBy) {
      children
        ..add(const SizedBox(height: 12))
        ..add(note);
    }
    if (summary?.status == RentalPaymentStatus.authorized &&
        rental.status != RentalStatus.cancelled) {
      children
        ..add(const SizedBox(height: 12))
        ..add(
          Text(
            RentalPaymentsCopy.authorizedNote,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        );
    }
    final canAct =
        info.load != RentalPaymentLoad.loading &&
        info.load != RentalPaymentLoad.failed &&
        payEnabled &&
        rental.status == RentalStatus.confirmed &&
        !secured &&
        isPayablePaymentStatus(summary?.status);
    if (canAct) {
      final open = isPaymentWindowOpen(rental.paymentOpensOn, today);
      final opensOn = rental.paymentOpensOn;
      final again = summary?.status == RentalPaymentStatus.cancelled;
      children
        ..add(const SizedBox(height: 12))
        ..add(
          FilledButton(
            onPressed: open ? onPay : null,
            child: Text(
              again ? RentalPaymentsCopy.payAgain : RentalsCopy.payNow,
            ),
          ),
        );
      if (!open && opensOn != null) {
        children
          ..add(const SizedBox(height: 8))
          ..add(
            Text(
              RentalsCopy.paymentOpensOn(formatDate(opensOn)),
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          );
      }
    }
    return SectionCard(
      title: RentalsCopy.paymentTitle,
      icon: Icons.credit_card,
      children: children,
    );
  }
}

class _Rows extends StatelessWidget {
  const _Rows({required this.summary});

  final RentalPaymentSummaryView summary;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final refunded = summary.refundedAmount ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                RentalPaymentsCopy.statusLabel,
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
            const SizedBox(width: 12),
            Flexible(child: PaymentStatusBadge(status: summary.status)),
          ],
        ),
        const SizedBox(height: 8),
        LabeledRow(
          label: summary.neverCharged
              ? RentalPaymentsCopy.amountNotCharged
              : RentalPaymentsCopy.amount,
          value: formatMoney(summary.amount, summary.currency),
        ),
        if (refunded > 0) ...[
          const SizedBox(height: 8),
          LabeledRow(
            label: RentalPaymentsCopy.refundedRow,
            value: formatMoney(refunded, summary.currency),
          ),
        ],
        if (summary.neverCharged) ...[
          const SizedBox(height: 8),
          Text(
            RentalPaymentsCopy.notCharged,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ],
        if (summary.status == RentalPaymentStatus.failed &&
            summary.failureReason != null) ...[
          const SizedBox(height: 8),
          Text(summary.failureReason!, style: TextStyle(color: scheme.error)),
        ],
      ],
    );
  }
}
