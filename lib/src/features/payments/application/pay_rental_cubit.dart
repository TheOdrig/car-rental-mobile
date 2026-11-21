import 'dart:async';
import 'dart:math' as math;

import 'package:car_rental_mobile/src/features/payments/domain/payment.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_failure.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_repository.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_sheet_gateway.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rentals_changes.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_failure.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_repository.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

const paymentPollCap = Duration(seconds: 30);
const paymentPollInitial = Duration(seconds: 1);
const paymentPollMax = Duration(seconds: 4);
const paymentFailureConfirm = Duration(seconds: 10);

Duration paymentPollDelay(int attempt) {
  final millis = paymentPollInitial.inMilliseconds * math.pow(2, attempt);
  return Duration(
    milliseconds: math.min(millis.toInt(), paymentPollMax.inMilliseconds),
  );
}

enum PayStep {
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

enum PayBlockReason {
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

final class PayRentalState {
  const PayRentalState({
    required this.rentalId,
    this.step = PayStep.preparing,
    this.intent,
    this.payBy,
    this.block,
    this.opensOn,
    this.failureReason,
    this.sheetFailed = false,
    this.sheetMessage,
    this.sheetDismissed = false,
    this.sheetOpen = false,
    this.retryAfterSeconds,
  });

  final int rentalId;
  final PayStep step;
  final PaymentIntent? intent;
  final DateTime? payBy;
  final PayBlockReason? block;
  final DateTime? opensOn;
  final String? failureReason;
  final bool sheetFailed;
  final String? sheetMessage;
  final bool sheetDismissed;
  final bool sheetOpen;
  final int? retryAfterSeconds;
}

class PayRentalCubit extends Cubit<PayRentalState> {
  PayRentalCubit({
    required this._payments,
    required this._rentals,
    required this._gateway,
    required this._changes,
    required this.rentalId,
    DateTime Function()? clock,
    Future<void> Function(Duration)? delay,
  }) : _clock = clock ?? DateTime.now,
       _delay = delay ?? Future<void>.delayed,
       super(PayRentalState(rentalId: rentalId));

  final PaymentRepository _payments;
  final RentalRepository _rentals;
  final PaymentSheetGateway _gateway;
  final RentalsChanges _changes;
  final int rentalId;
  final DateTime Function() _clock;
  final Future<void> Function(Duration) _delay;
  bool _busy = false;
  DateTime? _payBy;

  Future<void> prepare() async {
    if (_busy) return;
    _busy = true;
    try {
      await _prepare();
    } finally {
      _busy = false;
    }
  }

  Future<void> pay() async {
    final intent = state.intent;
    if (_busy || state.step != PayStep.ready || intent == null) return;
    final key = intent.publishableKey;
    if (!isTestPublishableKey(key)) {
      _emit(_blocked(PayBlockReason.configMissing));
      return;
    }
    _busy = true;
    try {
      _emit(
        PayRentalState(
          rentalId: rentalId,
          step: PayStep.ready,
          intent: intent,
          payBy: _payBy,
          sheetOpen: true,
        ),
      );
      PaymentSheetOutcome outcome;
      try {
        outcome = await _gateway.present(
          PaymentSheetRequest(
            publishableKey: key!,
            clientSecret: intent.clientSecret,
          ),
        );
      } on Object {
        outcome = const PaymentSheetFailed(uncertain: true);
      }
      if (isClosed) return;
      switch (outcome) {
        case PaymentSheetCompleted():
          _emit(PayRentalState(rentalId: rentalId, step: PayStep.processing));
          await _poll();
        case PaymentSheetDismissed():
          _emit(
            PayRentalState(
              rentalId: rentalId,
              step: PayStep.ready,
              intent: intent,
              payBy: _payBy,
              sheetDismissed: true,
            ),
          );
        case PaymentSheetFailed(uncertain: true):
          _emit(PayRentalState(rentalId: rentalId, step: PayStep.processing));
          await _confirmSecuredOrBack(intent);
        case PaymentSheetFailed(:final message):
          _emit(
            PayRentalState(
              rentalId: rentalId,
              step: PayStep.ready,
              intent: intent,
              payBy: _payBy,
              sheetFailed: true,
              sheetMessage: message,
            ),
          );
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> tryAgain() async {
    if (_busy) return;
    final step = state.step;
    _busy = true;
    try {
      if (step == PayStep.failed || step == PayStep.attemptCancelled) {
        _emit(PayRentalState(rentalId: rentalId));
        try {
          final summary = await _payments.getPayment(rentalId);
          if (isClosed) return;
          if (summary.status.isSecured) {
            _authorized();
            return;
          }
        } on PaymentNotFoundFailure {
          if (isClosed) return;
        } on Object {
          if (isClosed) return;
          _emit(
            PayRentalState(rentalId: rentalId, step: PayStep.statusUnreachable),
          );
          return;
        }
      }
      await _prepare();
    } finally {
      _busy = false;
    }
  }

  Future<void> refreshStatus() async {
    final step = state.step;
    if (_busy ||
        (step != PayStep.confirming && step != PayStep.statusUnreachable)) {
      return;
    }
    _busy = true;
    try {
      _emit(PayRentalState(rentalId: rentalId, step: PayStep.processing));
      await _poll();
    } finally {
      _busy = false;
    }
  }

  Future<void> _prepare() async {
    _emit(PayRentalState(rentalId: rentalId));
    Rental? rental;
    try {
      rental = await _rentals.rental(rentalId);
    } on RentalNotFoundFailure {
      _emit(_blocked(PayBlockReason.notFound));
      return;
    } on Object {
      rental = null;
    }
    if (isClosed) return;
    _payBy = rental?.paymentDueBy;
    if (rental != null) {
      final early = _preflight(rental);
      if (early != null) {
        if (early.step == PayStep.authorized) _changes.notify(source: this);
        _emit(early);
        return;
      }
    }
    PaymentIntent intent;
    try {
      intent = await _payments.createPaymentIntent(rentalId);
    } on PaymentConflictFailure {
      await _afterConflict();
      return;
    } on PaymentNotConfirmedFailure {
      await _afterNotConfirmed();
      return;
    } on PaymentFailure catch (failure) {
      if (isClosed) return;
      _emit(_blockedBy(failure));
      return;
    } on Object {
      if (isClosed) return;
      _emit(_blocked(PayBlockReason.unavailable));
      return;
    }
    if (isClosed) return;
    if (intent.isSecured) {
      _authorized();
      return;
    }
    switch (intent.status) {
      case RentalPaymentStatus.cancelled:
        _emit(
          PayRentalState(
            rentalId: rentalId,
            step: PayStep.attemptCancelled,
            intent: intent,
            payBy: _payBy,
          ),
        );
      case RentalPaymentStatus.refunded:
        _emit(_blocked(PayBlockReason.alreadyPaid));
      default:
        if (!isTestPublishableKey(intent.publishableKey)) {
          _emit(_blocked(PayBlockReason.configMissing));
          return;
        }
        _emit(
          PayRentalState(
            rentalId: rentalId,
            step: PayStep.ready,
            intent: intent,
            payBy: _payBy,
          ),
        );
    }
  }

  PayRentalState? _preflight(Rental rental) {
    if (rental.status == RentalStatus.cancelled) {
      return _blocked(PayBlockReason.rentalCancelled);
    }
    if (rental.isPaymentSecured) {
      return PayRentalState(rentalId: rentalId, step: PayStep.authorized);
    }
    if (rental.status == RentalStatus.requested) {
      return _blocked(PayBlockReason.notConfirmed);
    }
    if (!isPaymentWindowOpen(rental.paymentOpensOn, dayOf(_clock().toUtc()))) {
      return _blocked(
        PayBlockReason.windowNotOpen,
        opensOn: rental.paymentOpensOn,
      );
    }
    return null;
  }

  Future<void> _afterConflict() async {
    _changes.notify(source: this);
    Rental? rental;
    try {
      rental = await _rentals.rental(rentalId);
    } on Object {
      rental = null;
    }
    if (isClosed) return;
    if (rental != null && rental.status == RentalStatus.cancelled) {
      _emit(_blocked(PayBlockReason.rentalCancelled));
      return;
    }
    var secured = rental?.isPaymentSecured ?? false;
    if (!secured) {
      try {
        secured = (await _payments.getPayment(rentalId)).status.isSecured;
      } on Object {
        secured = false;
      }
    }
    if (isClosed) return;
    _emit(
      _blocked(
        secured ? PayBlockReason.alreadyPaid : PayBlockReason.unavailable,
      ),
    );
  }

  Future<void> _afterNotConfirmed() async {
    var reason = PayBlockReason.notConfirmed;
    try {
      final rental = await _rentals.rental(rentalId);
      if (rental.status == RentalStatus.cancelled) {
        reason = PayBlockReason.rentalCancelled;
      }
    } on Object {
      reason = PayBlockReason.notConfirmed;
    }
    if (isClosed) return;
    _emit(_blocked(reason));
  }

  Future<void> _confirmSecuredOrBack(PaymentIntent intent) async {
    try {
      final summary = await _payments.getPayment(rentalId);
      if (isClosed) return;
      if (summary.status.isSecured) {
        _authorized();
        return;
      }
    } on PaymentNotFoundFailure {
      if (isClosed) return;
    } on Object {
      if (isClosed) return;
      _emit(
        PayRentalState(rentalId: rentalId, step: PayStep.statusUnreachable),
      );
      return;
    }
    _emit(
      PayRentalState(
        rentalId: rentalId,
        step: PayStep.ready,
        intent: intent,
        payBy: _payBy,
        sheetFailed: true,
      ),
    );
    return;
  }

  Future<void> _poll() async {
    final started = _clock();
    var attempt = 0;
    DateTime? firstFailedAt;
    PaymentSummary? lastFailed;
    while (true) {
      PaymentSummary summary;
      try {
        summary = await _payments.getPayment(rentalId);
      } on Object {
        if (isClosed) return;
        _emit(
          PayRentalState(rentalId: rentalId, step: PayStep.statusUnreachable),
        );
        return;
      }
      if (isClosed) return;
      if (summary.status.isSecured) {
        _authorized();
        return;
      }
      if (summary.status == RentalPaymentStatus.failed) {
        final first = firstFailedAt;
        if (first == null) {
          firstFailedAt = _clock();
        } else if (_clock().difference(first) >= paymentFailureConfirm) {
          _emit(_failedState(summary));
          return;
        }
        lastFailed = summary;
      } else {
        firstFailedAt = null;
        lastFailed = null;
      }
      if (_clock().difference(started) >= paymentPollCap) {
        final failed = lastFailed;
        _emit(
          failed == null
              ? PayRentalState(rentalId: rentalId, step: PayStep.confirming)
              : _failedState(failed),
        );
        return;
      }
      await _delay(paymentPollDelay(attempt));
      attempt++;
      if (isClosed) return;
    }
  }

  PayRentalState _failedState(PaymentSummary summary) {
    return PayRentalState(
      rentalId: rentalId,
      step: PayStep.failed,
      failureReason: summary.failureReason,
    );
  }

  void _authorized() {
    _changes.notify(source: this);
    _emit(PayRentalState(rentalId: rentalId, step: PayStep.authorized));
  }

  PayRentalState _blocked(
    PayBlockReason reason, {
    DateTime? opensOn,
    int? retryAfterSeconds,
  }) {
    return PayRentalState(
      rentalId: rentalId,
      step: PayStep.blocked,
      block: reason,
      opensOn: opensOn,
      retryAfterSeconds: retryAfterSeconds,
    );
  }

  PayRentalState _blockedBy(PaymentFailure failure) {
    return switch (failure) {
      PaymentWindowNotOpenFailure(:final opensOn) => _blocked(
        PayBlockReason.windowNotOpen,
        opensOn: opensOn,
      ),
      PaymentDeadlinePassedFailure() => _blocked(PayBlockReason.deadlinePassed),
      PaymentNotConfirmedFailure() => _blocked(PayBlockReason.notConfirmed),
      PaymentConflictFailure() => _blocked(PayBlockReason.alreadyPaid),
      PaymentNotFoundFailure() => _blocked(PayBlockReason.notFound),
      PaymentRateLimitedFailure(:final retryAfterSeconds) => _blocked(
        PayBlockReason.rateLimited,
        retryAfterSeconds: retryAfterSeconds,
      ),
      PaymentConfigMissingFailure() => _blocked(PayBlockReason.configMissing),
      PaymentUnavailableFailure() ||
      PaymentUncertainFailure() ||
      PaymentUnknownFailure() => _blocked(PayBlockReason.unavailable),
    };
  }

  void _emit(PayRentalState next) {
    if (!isClosed) emit(next);
  }
}
