import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_payment_copy.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rentals_copy.dart';
import 'package:car_rental_mobile/src/shared/format.dart';
import 'package:car_rental_mobile/src/shared/presentation/notice_banner.dart';
import 'package:car_rental_mobile/src/shared/presentation/section_card.dart';
import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

enum CancelDialogVariant { list, detail }

enum CancelDialogPhase { confirm, cancelling, failed }

@immutable
class CancelDialogState {
  const CancelDialogState({
    required this.rental,
    required this.variant,
    this.phase = CancelDialogPhase.confirm,
    this.errorMessage,
    this.outcome = CancelPaymentOutcome.none,
  });

  final Rental rental;
  final CancelDialogVariant variant;
  final CancelDialogPhase phase;
  final String? errorMessage;
  final CancelPaymentOutcome outcome;
}

class CancelDialogLayer extends StatelessWidget {
  const CancelDialogLayer({
    required this.child,
    required this.dialog,
    required this.onKeep,
    required this.onConfirm,
    super.key,
  });

  final Widget child;
  final CancelDialogState? dialog;
  final VoidCallback onKeep;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final state = dialog;
    return Stack(
      children: [
        Positioned.fill(child: child),
        if (state != null) ...[
          Positioned.fill(
            child: ModalBarrier(
              color: Colors.black54,
              dismissible: state.phase != CancelDialogPhase.cancelling,
              onDismiss: onKeep,
            ),
          ),
          Positioned.fill(
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: CancelRentalDialog(
                    state: state,
                    onKeep: onKeep,
                    onConfirm: onConfirm,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class CancelRentalDialog extends StatelessWidget {
  const CancelRentalDialog({
    required this.state,
    required this.onKeep,
    required this.onConfirm,
    super.key,
  });

  final CancelDialogState state;
  final VoidCallback onKeep;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final list = state.variant == CancelDialogVariant.list;
    final cancelling = state.phase == CancelDialogPhase.cancelling;
    final rental = state.rental;
    final title = list
        ? RentalsCopy.cancelListTitle
        : RentalsCopy.cancelDetailTitle;
    final outcome = state.outcome;
    final description = list || outcome != CancelPaymentOutcome.none
        ? RentalsCopy.cancelListDescription
        : RentalsCopy.cancelDetailDescription;
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      namesRoute: true,
      label: title,
      child: Material(
        color: scheme.surface,
        elevation: 6,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                if (list) ...[
                  const SizedBox(height: 16),
                  _Summary(rental: rental),
                ],
                if (outcome != CancelPaymentOutcome.none) ...[
                  const SizedBox(height: 16),
                  _OutcomeNote(
                    outcome: outcome,
                    amount: formatMoney(rental.totalPrice, rental.currency),
                  ),
                ],
                if (state.phase == CancelDialogPhase.failed &&
                    state.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  NoticeBanner.error(
                    title: RentalsCopy.cancelFailedTitle,
                    message: state.errorMessage!,
                  ),
                ],
                const SizedBox(height: 20),
                OutlinedButton(
                  onPressed: cancelling ? null : onKeep,
                  child: const Text(RentalsCopy.keepRental),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: scheme.error,
                    foregroundColor: scheme.onError,
                  ),
                  onPressed: cancelling ? null : onConfirm,
                  child: cancelling
                      ? const Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          children: [
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            Text(RentalsCopy.cancelling),
                          ],
                        )
                      : Text(
                          list
                              ? RentalsCopy.cancelListConfirm
                              : RentalsCopy.cancelDetailConfirm,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OutcomeNote extends StatelessWidget {
  const _OutcomeNote({required this.outcome, required this.amount});

  final CancelPaymentOutcome outcome;
  final String amount;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final color = tokens.primarySubtleForeground;
    final text = switch (outcome) {
      CancelPaymentOutcome.authorized =>
        RentalPaymentsProposedCopy.cancelAuthorized(amount),
      CancelPaymentOutcome.captured =>
        RentalPaymentsProposedCopy.cancelCaptured(amount),
      _ => RentalPaymentsProposedCopy.cancelUnpaid,
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.primarySubtle,
        border: Border.all(color: color.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.credit_card, size: 18, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: color)),
          ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.rental});

  final Rental rental;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
        border: Border.all(color: scheme.outline),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LabeledRow(
            label: RentalsCopy.cancelVehicle,
            value: rental.car?.name ?? '',
          ),
          const SizedBox(height: 8),
          LabeledRow(
            label: RentalsCopy.cancelDates,
            value:
                '${formatDate(rental.startDate)} - ${formatDate(rental.endDate)}',
          ),
          const SizedBox(height: 8),
          LabeledRow(
            label: RentalsCopy.cancelTotal,
            value: formatMoney(rental.totalPrice, rental.currency),
          ),
        ],
      ),
    );
  }
}
