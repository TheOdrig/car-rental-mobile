import 'package:car_rental_mobile/src/features/payments/application/pay_rental_cubit.dart';
import 'package:car_rental_mobile/src/features/payments/presentation/pay_rental_view_state.dart';
import 'package:car_rental_mobile/src/features/payments/presentation/payments_copy.dart';

PayRentalViewState payRentalViewState(PayRentalState state) {
  final intent = state.intent;
  final ready = state.step == PayStep.ready;
  return PayRentalViewState(
    rentalId: state.rentalId,
    phase: switch (state.step) {
      PayStep.preparing => PayRentalPhase.preparing,
      PayStep.ready => PayRentalPhase.ready,
      PayStep.processing => PayRentalPhase.processing,
      PayStep.confirming => PayRentalPhase.confirming,
      PayStep.statusUnreachable => PayRentalPhase.statusUnreachable,
      PayStep.authorized => PayRentalPhase.authorized,
      PayStep.failed => PayRentalPhase.failed,
      PayStep.attemptCancelled => PayRentalPhase.attemptCancelled,
      PayStep.blocked => PayRentalPhase.blocked,
    },
    amount: intent?.amount,
    currency: intent?.currency,
    payBy: ready ? state.payBy : null,
    block: switch (state.block) {
      null => null,
      PayBlockReason.windowNotOpen => PayRentalBlock.windowNotOpen,
      PayBlockReason.deadlinePassed => PayRentalBlock.deadlinePassed,
      PayBlockReason.notConfirmed => PayRentalBlock.notConfirmed,
      PayBlockReason.alreadyPaid => PayRentalBlock.alreadyPaid,
      PayBlockReason.rentalCancelled => PayRentalBlock.rentalCancelled,
      PayBlockReason.notFound => PayRentalBlock.notFound,
      PayBlockReason.unavailable => PayRentalBlock.unavailable,
      PayBlockReason.configMissing => PayRentalBlock.configMissing,
      PayBlockReason.rateLimited => PayRentalBlock.rateLimited,
    },
    opensOn: state.opensOn,
    failureReason: state.failureReason,
    inlineError: ready && state.sheetFailed
        ? state.sheetMessage ?? PaymentsCopy.sheetFallback
        : null,
    sheetDismissed: state.sheetDismissed,
    sheetOpen: state.sheetOpen,
    retryAfterSeconds: state.retryAfterSeconds,
  );
}
