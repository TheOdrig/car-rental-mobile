import 'package:car_rental_mobile/src/features/catalog/domain/car_status.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/booking_card.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_detail_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_list_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_request_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_failure.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_cancel_dialog.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_payment_card.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_payment_copy.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_request_screen.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rentals_copy.dart';

String carUnavailableText(String? status) {
  return switch (status) {
    'maintenance' ||
    'inspection' => 'This car is in $status and cannot be booked right now.',
    'damaged' => 'This car is damaged and cannot be booked right now.',
    _ => 'This car cannot be booked right now.',
  };
}

String _carStatusWord(CarStatus status) => switch (status) {
  CarStatus.available => 'available',
  CarStatus.maintenance => 'maintenance',
  CarStatus.damaged => 'damaged',
  CarStatus.inspection => 'inspection',
};

String? requestBlockedText(RentalRequestState state) {
  final car = state.car;
  if (car != null && !car.isAvailable) {
    return carUnavailableText(_carStatusWord(car.status));
  }
  return switch (state.failure) {
    RentalDatesUnavailableFailure() => RentalsCopy.carBooked,
    RentalCarUnavailableFailure(:final carStatus) => carUnavailableText(
      carStatus,
    ),
    _ => null,
  };
}

String? requestErrorText(RentalFailure? failure) {
  return switch (failure) {
    null ||
    RentalDatesUnavailableFailure() ||
    RentalCarUnavailableFailure() => null,
    RentalOpenLimitFailure(:final limit) => RentalsCopy.openRequestLimit(limit),
    RentalTooLongFailure(:final days) => RentalsCopy.tooLong(days),
    RentalTooFarAheadFailure(:final days) => RentalsCopy.tooFarAhead(days),
    RentalStartInPastFailure() => RentalsCopy.startInPast,
    RentalEndBeforeStartFailure() => RentalsCopy.endBeforeStart,
    RentalRateLimitedFailure(:final retryAfterSeconds) =>
      retryAfterSeconds == null || retryAfterSeconds <= 0
          ? RentalsCopy.rateLimitedGeneric
          : RentalsCopy.rateLimited(retryAfterSeconds),
    _ => RentalsProposedCopy.genericError,
  };
}

String dateIssueText(DateIssue issue) {
  return switch (issue) {
    DateIssue.startInPast => RentalsCopy.startInPast,
    DateIssue.endBeforeStart => RentalsCopy.endBeforeStart,
    DateIssue.tooLong => RentalsCopy.tooLong(maxRentalDays),
    DateIssue.tooFarAhead => RentalsCopy.tooFarAhead(maxLeadDays),
  };
}

RentalRequestViewState requestViewState(RentalRequestState state) {
  final issue = state.dateIssue;
  return RentalRequestViewState(
    status: switch (state.phase) {
      RentalRequestPhase.loading => RentalRequestStatus.loading,
      RentalRequestPhase.loadFailed => RentalRequestStatus.loadFailed,
      RentalRequestPhase.carNotFound => RentalRequestStatus.carNotFound,
      RentalRequestPhase.missingDates => RentalRequestStatus.missingDates,
      RentalRequestPhase.invalidDates => RentalRequestStatus.invalidDates,
      RentalRequestPhase.ready => RentalRequestStatus.ready,
    },
    car: state.car,
    startDate: state.startDate,
    endDate: state.endDate,
    pricePhase: switch (state.pricePhase) {
      RentalPricePhase.loading => PricePhase.loading,
      RentalPricePhase.ready => PricePhase.ready,
      RentalPricePhase.failed => PricePhase.failed,
    },
    price: state.price,
    notes: state.notes,
    submit: switch (state.submit) {
      RentalSubmitStep.idle => RentalSubmitPhase.idle,
      RentalSubmitStep.submitting => RentalSubmitPhase.submitting,
      RentalSubmitStep.success => RentalSubmitPhase.success,
      RentalSubmitStep.uncertain => RentalSubmitPhase.uncertain,
    },
    errorMessage: requestErrorText(state.failure),
    blockedMessage: requestBlockedText(state),
    invalidDatesMessage: issue == null ? null : dateIssueText(issue),
    createdRentalId: state.createdRental?.id,
  );
}

CancelDialogState? cancelDialogState(
  RentalCancelState? cancel,
  CancelDialogVariant variant,
) {
  if (cancel == null) return null;
  return CancelDialogState(
    rental: cancel.rental,
    variant: variant,
    outcome: cancel.outcome,
    phase: switch (cancel.step) {
      RentalCancelStep.confirm => CancelDialogPhase.confirm,
      RentalCancelStep.cancelling => CancelDialogPhase.cancelling,
      RentalCancelStep.failed => CancelDialogPhase.failed,
    },
    errorMessage: cancel.step == RentalCancelStep.failed
        ? switch (cancel.failure) {
            RentalCancelNotAllowedFailure() => RentalsCopy.cancelNotAllowed,
            RentalPaymentFailedFailure() =>
              RentalPaymentsProposedCopy.cancelPaymentFailed,
            _ => RentalsProposedCopy.genericError,
          }
        : null,
  );
}

CancelPaymentOutcome cancelPaymentOutcome(Rental rental) =>
    cancelOutcomeFor(rental.status, rental.paymentStatus);

RentalPaymentInfo? rentalPaymentInfo(RentalDetailState state) {
  final payment = state.payment;
  return switch (state.paymentPhase) {
    RentalPaymentPhase.none => null,
    RentalPaymentPhase.loading => const RentalPaymentInfo(
      load: RentalPaymentLoad.loading,
    ),
    RentalPaymentPhase.notStarted => const RentalPaymentInfo(
      load: RentalPaymentLoad.notStarted,
    ),
    RentalPaymentPhase.failed => const RentalPaymentInfo(
      load: RentalPaymentLoad.failed,
    ),
    RentalPaymentPhase.loaded when payment != null => RentalPaymentInfo(
      summary: RentalPaymentSummaryView(
        status: payment.status,
        amount: payment.amount,
        currency: payment.currency,
        refundedAmount: payment.refundedAmount,
        failureReason: payment.failureReason,
      ),
    ),
    RentalPaymentPhase.loaded => const RentalPaymentInfo(
      load: RentalPaymentLoad.notStarted,
    ),
  };
}
