import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_cancel_dialog.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_payment_card.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_widgets.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rentals_copy.dart';
import 'package:car_rental_mobile/src/shared/format.dart';
import 'package:car_rental_mobile/src/shared/presentation/car_image.dart';
import 'package:car_rental_mobile/src/shared/presentation/content_width.dart';
import 'package:car_rental_mobile/src/shared/presentation/refresh_area.dart';
import 'package:car_rental_mobile/src/shared/presentation/section_card.dart';
import 'package:car_rental_mobile/src/shared/presentation/skeleton.dart';
import 'package:car_rental_mobile/src/shared/presentation/status_view.dart';
import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

enum RentalDetailStatus { loading, ready, notFound, failure }

@immutable
class RentalDetailViewState {
  const RentalDetailViewState({
    required this.today,
    this.status = RentalDetailStatus.ready,
    this.rental,
    this.cancelDialog,
    this.payment,
  });

  final DateTime today;
  final RentalDetailStatus status;
  final Rental? rental;
  final CancelDialogState? cancelDialog;
  final RentalPaymentInfo? payment;
}

class RentalDetailScreen extends StatelessWidget {
  const RentalDetailScreen({
    required this.state,
    required this.onBack,
    required this.onRetry,
    required this.onOpenRentals,
    required this.onBrowseCars,
    required this.onCancel,
    required this.onKeepRental,
    required this.onConfirmCancel,
    required this.onPay,
    required this.onOpenCar,
    this.onRefresh,
    this.payEnabled = true,
    this.cancelConfirmedEnabled = false,
    super.key,
  });

  final RentalDetailViewState state;
  final VoidCallback onBack;
  final VoidCallback onRetry;
  final VoidCallback onOpenRentals;
  final VoidCallback onBrowseCars;
  final VoidCallback onCancel;
  final VoidCallback onKeepRental;
  final VoidCallback onConfirmCancel;
  final VoidCallback onPay;
  final ValueChanged<int> onOpenCar;
  final Future<void> Function()? onRefresh;
  final bool payEnabled;
  final bool cancelConfirmedEnabled;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: onBack),
        title: const Text(RentalsCopy.rentalsLabel),
        backgroundColor: Theme.of(context).colorScheme.surface,
        scrolledUnderElevation: 0,
      ),
      body: CancelDialogLayer(
        dialog: state.cancelDialog,
        onKeep: onKeepRental,
        onConfirm: onConfirmCancel,
        child: switch (state.status) {
          RentalDetailStatus.loading => const _DetailSkeleton(),
          RentalDetailStatus.notFound => ListView(
            padding: centeredPadding(context, top: 16, bottom: 16),
            children: [
              StateMessage(
                icon: Icons.help_outline,
                title: RentalsCopy.pageNotFoundTitle,
                description: RentalsCopy.pageNotFoundMessage,
                action: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      onPressed: onOpenRentals,
                      child: const Text(RentalsCopy.myRentals),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: onBrowseCars,
                      child: const Text(RentalsCopy.browseCars),
                    ),
                  ],
                ),
              ),
            ],
          ),
          RentalDetailStatus.failure => ListView(
            padding: centeredPadding(context, top: 16, bottom: 16),
            children: [
              StateMessage(
                icon: Icons.error_outline,
                title: RentalsCopy.detailErrorTitle,
                description: RentalsCopy.detailErrorMessage,
                action: OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text(RentalsCopy.tryAgain),
                ),
              ),
            ],
          ),
          RentalDetailStatus.ready => _ReadyBody(screen: this),
        },
      ),
    );
  }
}

class _ReadyBody extends StatelessWidget {
  const _ReadyBody({required this.screen});

  final RentalDetailScreen screen;

  @override
  Widget build(BuildContext context) {
    final state = screen.state;
    final rental = state.rental!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    final car = rental.car;
    final canCancel =
        canCancelFromApp(rental.status) ||
        (screen.cancelConfirmedEnabled &&
            rental.status == RentalStatus.confirmed);
    final paymentInfo = state.payment;
    final hasNotes =
        rental.notes != null ||
        rental.approvalNotes != null ||
        rental.pickupNotes != null ||
        rental.returnNotes != null;
    final showPayment =
        (paymentInfo != null && rental.status != RentalStatus.requested) ||
        (screen.payEnabled && rental.status == RentalStatus.confirmed) ||
        (rental.status != RentalStatus.requested &&
            rental.status != RentalStatus.cancelled &&
            rental.isPaymentSecured);
    final list = ListView(
      physics: screen.onRefresh == null
          ? null
          : const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Semantics(
          header: true,
          child: Text(
            '${RentalsCopy.rentalPrefix} ${rentalReference(rental.id)}',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            RentalStatusBadge(status: rental.status),
            Text(
              RentalsCopy.bookedOn(formatDateTime(rental.createTime)),
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
        if (rental.status == RentalStatus.cancelled) ...[
          const SizedBox(height: 8),
          RentalCancellationNotice(
            cancelledBy: rental.cancelledBy,
            reason: rental.cancellationReason,
          ),
        ],
        if (canCancel) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: screen.onCancel,
            style: OutlinedButton.styleFrom(
              foregroundColor: tokens.dangerSubtleForeground,
              backgroundColor: tokens.dangerSubtle,
              side: BorderSide(
                color: tokens.dangerSubtleForeground.withValues(alpha: 0.3),
              ),
            ),
            icon: const Icon(Icons.close, size: 18),
            label: const Text(RentalsCopy.cancelAction),
          ),
        ],
        if (showPayment) ...[
          const SizedBox(height: 16),
          if (paymentInfo != null)
            RentalPaymentStatusCard(
              rental: rental,
              today: state.today,
              info: paymentInfo,
              payEnabled: screen.payEnabled,
              onPay: screen.onPay,
            )
          else
            _PaymentCard(
              rental: rental,
              today: state.today,
              payEnabled: screen.payEnabled,
              onPay: screen.onPay,
            ),
        ],
        const SizedBox(height: 16),
        SectionCard(
          title: RentalsCopy.vehicleDetails,
          children: [
            InkWell(
              onTap: car == null ? null : () => screen.onOpenCar(car.id),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(tokens.radiusMd),
                    child: CarImage(
                      url: car?.thumbnailUrl,
                      label: car?.name ?? '',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    car?.name ?? '',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (car?.licensePlate != null)
                    Text(
                      car!.licensePlate!,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (hasNotes) ...[
          const SizedBox(height: 16),
          SectionCard(
            title: RentalsCopy.notesCardTitle,
            icon: Icons.edit_outlined,
            children: [
              if (rental.notes != null)
                _Note(
                  label: RentalsCopy.bookingNote,
                  text: rental.notes!,
                  background: scheme.surfaceContainerHighest,
                  foreground: scheme.onSurfaceVariant,
                ),
              if (rental.approvalNotes != null)
                _Note(
                  label: RentalsCopy.approvalNote,
                  text: rental.approvalNotes!,
                  background: tokens.successSubtle,
                  foreground: tokens.successSubtleForeground,
                ),
              if (rental.pickupNotes != null)
                _Note(
                  label: RentalsCopy.pickupNote,
                  text: rental.pickupNotes!,
                  background: tokens.primarySubtle,
                  foreground: tokens.primarySubtleForeground,
                ),
              if (rental.returnNotes != null)
                _Note(
                  label: RentalsCopy.returnNote,
                  text: rental.returnNotes!,
                  background: scheme.surfaceContainerHighest,
                  foreground: scheme.onSurfaceVariant,
                ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        _PeriodCard(rental: rental),
        const SizedBox(height: 16),
        _SummaryCard(rental: rental),
        const SizedBox(height: 16),
        SectionCard(
          title: RentalsCopy.timelineTitle,
          children: [_Timeline(rental: rental)],
        ),
      ],
    );
    final refresh = screen.onRefresh;
    return refresh == null
        ? list
        : RefreshArea(onRefresh: refresh, child: list);
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({
    required this.rental,
    required this.today,
    required this.payEnabled,
    required this.onPay,
  });

  final Rental rental;
  final DateTime today;
  final bool payEnabled;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final payable =
        payEnabled &&
        rental.status == RentalStatus.confirmed &&
        !rental.isPaymentSecured;
    final open = isPaymentWindowOpen(rental.paymentOpensOn, today);
    final opensOn = rental.paymentOpensOn;
    return SectionCard(
      title: RentalsCopy.paymentTitle,
      icon: Icons.credit_card,
      children: [
        RentalPaymentNote(rental: rental, payEnabled: payEnabled),
        if (payable) ...[
          const SizedBox(height: 12),
          FilledButton(
            onPressed: open ? onPay : null,
            child: const Text(RentalsCopy.payNow),
          ),
          if (!open && opensOn != null) ...[
            const SizedBox(height: 8),
            Text(
              RentalsCopy.paymentOpensOn(formatDate(opensOn)),
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ],
        ],
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({
    required this.label,
    required this.text,
    required this.background,
    required this.foreground,
  });

  final String label;
  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: background,
          border: Border.all(color: foreground.withValues(alpha: 0.3)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(fontWeight: FontWeight.w600, color: foreground),
            ),
            const SizedBox(height: 4),
            Text(text, style: TextStyle(color: foreground)),
          ],
        ),
      ),
    );
  }
}

class _PeriodCard extends StatelessWidget {
  const _PeriodCard({required this.rental});

  final Rental rental;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final returnedAt = rental.returnedAt;
    final returnedEarly =
        returnedAt != null && dayOf(returnedAt) != dayOf(rental.endDate);
    return SectionCard(
      title: RentalsCopy.periodTitle,
      icon: Icons.calendar_today_outlined,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              formatDays(rental.days).toUpperCase(),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _PeriodCell(
          label: RentalsCopy.pickUp,
          date: formatDate(rental.startDate),
        ),
        const SizedBox(height: 12),
        _PeriodCell(
          label: returnedAt != null
              ? RentalsCopy.returnedLabel
              : RentalsCopy.returnLabel,
          date: formatDate(
            (returnedEarly ? returnedAt : null) ?? rental.endDate,
          ),
          note: returnedEarly
              ? RentalsCopy.bookedUntil(formatDate(rental.endDate))
              : null,
        ),
      ],
    );
  }
}

class _PeriodCell extends StatelessWidget {
  const _PeriodCell({required this.label, required this.date, this.note});

  final String label;
  final String date;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          date,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        if (note != null)
          Text(note!, style: TextStyle(color: scheme.onSurfaceVariant)),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.rental});

  final Rental rental;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final currency = rental.currency;
    final listed = rental.priceAdjustments.where((a) => a.amount != 0).toList();
    final savings = rental.totalSavings;
    return SectionCard(
      title: RentalsCopy.summaryTitle,
      icon: Icons.credit_card,
      children: [
        LabeledRow(
          label: RentalsCopy.dailyRate,
          value: formatMoney(baseDailyRate(rental), currency),
        ),
        if (dailyRateIsRounded(rental)) ...[
          const SizedBox(height: 4),
          Text(
            RentalsCopy.roundedNote(
              rental.days,
              formatMoney(baseDailyRate(rental), currency),
            ),
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
          ),
        ],
        const SizedBox(height: 8),
        LabeledRow(label: RentalsCopy.duration, value: formatDays(rental.days)),
        if (rental.originalPrice != null) ...[
          const SizedBox(height: 8),
          LabeledRow(
            label: RentalsCopy.subtotal,
            value: formatMoney(rental.originalPrice!, currency),
          ),
        ],
        for (final entry in listed) ...[
          const SizedBox(height: 8),
          LabeledRow(
            label: entry.label,
            value:
                '${entry.amount < 0 ? '-' : '+'}'
                '${formatMoney(entry.amount.abs(), currency)}',
            valueColor: entry.amount < 0
                ? tokens.successSubtleForeground
                : null,
          ),
        ],
        if (listed.isEmpty && savings != null && savings > 0) ...[
          const SizedBox(height: 8),
          LabeledRow(
            label: RentalsCopy.savings,
            value: '-${formatMoney(savings, currency)}',
            valueColor: tokens.successSubtleForeground,
          ),
        ],
        const Divider(height: 24),
        LabeledRow(
          label: RentalsCopy.total,
          value: formatMoney(rental.totalPrice, currency),
          bold: true,
        ),
      ],
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.rental});

  final Rental rental;

  static const _labels = [
    RentalsCopy.bookingConfirmed,
    RentalsCopy.pickupScheduled,
    RentalsCopy.rentalActive,
    RentalsCopy.returnComplete,
  ];

  static const _icons = [
    Icons.calendar_today_outlined,
    Icons.place_outlined,
    Icons.directions_car_outlined,
    Icons.check_box_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    if (rental.status == RentalStatus.cancelled) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: tokens.dangerSubtle,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.cancel_outlined, color: scheme.error),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    RentalsCopy.cancelledTitle,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: scheme.error,
                    ),
                  ),
                  Text(
                    RentalsCopy.cancelledDescription,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    final current = switch (rental.status) {
      RentalStatus.requested || RentalStatus.confirmed => 1,
      RentalStatus.inUse => 3,
      _ => 4,
    };
    final complete = rental.status == RentalStatus.returned;
    return Semantics(
      container: true,
      label: RentalsCopy.timelineTitle,
      child: Column(
        children: [
          for (var i = 0; i < 4; i++)
            _TimelineStep(
              index: i,
              id: i + 1,
              current: current,
              complete: complete,
              last: i == 3,
              rental: rental,
            ),
        ],
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.index,
    required this.id,
    required this.current,
    required this.complete,
    required this.last,
    required this.rental,
  });

  final int index;
  final int id;
  final int current;
  final bool complete;
  final bool last;
  final Rental rental;

  (String, String) _text() {
    final done = id < current;
    final isCurrent = id == current;
    final start = formatDate(rental.startDate);
    final end = formatDate(rental.endDate);
    final confirmedAt = rental.confirmedAt;
    final pickedUpAt = rental.pickedUpAt;
    final returnedAt = rental.returnedAt;
    switch (id) {
      case 1:
        if (rental.status == RentalStatus.requested) {
          return (RentalsCopy.requestSubmitted, RentalsCopy.waitingReview);
        }
        return (
          _Timeline._labels[0],
          confirmedAt == null
              ? RentalsCopy.adminApproved
              : RentalsCopy.approvedAt(formatDateTime(confirmedAt)),
        );
      case 2:
        return (
          _Timeline._labels[1],
          done
              ? (pickedUpAt == null
                    ? RentalsCopy.vehiclePickedUp
                    : RentalsCopy.pickedUpAt(formatDateTime(pickedUpAt)))
              : RentalsCopy.pickUpFrom(start),
        );
      case 3:
        return (
          _Timeline._labels[2],
          done
              ? (pickedUpAt == null
                    ? RentalsCopy.vehicleWasInUse
                    : RentalsCopy.inUseSince(formatDateTime(pickedUpAt)))
              : isCurrent
              ? (pickedUpAt == null
                    ? RentalsCopy.vehicleWithYou
                    : RentalsCopy.inUseSince(formatDateTime(pickedUpAt)))
              : RentalsCopy.startsAtPickup,
        );
      default:
        return (
          _Timeline._labels[3],
          isCurrent
              ? (returnedAt == null
                    ? RentalsCopy.vehicleReturned
                    : RentalsCopy.returnedAtLabel(formatDateTime(returnedAt)))
              : RentalsCopy.returnDue(end),
        );
    }
  }

  String? _detail() {
    if (id != current || complete) return null;
    return switch (id) {
      1 => RentalsCopy.startsOn(formatDate(rental.startDate)),
      3 => RentalsCopy.returnsOn(formatDate(rental.endDate)),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    final isCompleted = id < current || complete;
    final isCurrent = id == current && !complete;
    final text = _text();
    final detail = _detail();
    final color = isCompleted
        ? tokens.successSubtleForeground
        : isCurrent
        ? scheme.primary
        : scheme.onSurfaceVariant;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCompleted
                      ? tokens.success
                      : isCurrent
                      ? scheme.primary.withValues(alpha: 0.1)
                      : scheme.surfaceContainerHighest,
                  border: Border.all(
                    color: isCurrent ? scheme.primary : scheme.outline,
                    width: 2,
                  ),
                ),
                child: Icon(
                  isCompleted
                      ? Icons.check_circle_outline
                      : _Timeline._icons[index],
                  size: 20,
                  color: isCompleted
                      ? scheme.surface
                      : isCurrent
                      ? scheme.primary
                      : scheme.onSurfaceVariant,
                ),
              ),
              if (!last)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: isCompleted ? tokens.success : scheme.outline,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    label:
                        '${text.$1}, ${text.$2}'
                        '${isCurrent ? ', current step' : ''}',
                    excludeSemantics: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          text.$1,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: color,
                          ),
                        ),
                        Text(
                          text.$2,
                          style: TextStyle(
                            fontSize: 13,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.05),
                        border: Border.all(
                          color: scheme.primary.withValues(alpha: 0.2),
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 16,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              detail,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: scheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return SkeletonList(
      padding: centeredPadding(context, top: 16, bottom: 16),
      children: const [
        SkeletonBox(width: 220, height: 28),
        SizedBox(height: 12),
        SkeletonBox(width: 160),
        SizedBox(height: 24),
        AspectRatio(aspectRatio: 16 / 10, child: SkeletonBox(height: 160)),
        SizedBox(height: 16),
        SkeletonBox(width: 180, height: 20),
        SizedBox(height: 24),
        SkeletonBox(height: 96),
        SizedBox(height: 16),
        SkeletonBox(height: 140),
      ],
    );
  }
}
