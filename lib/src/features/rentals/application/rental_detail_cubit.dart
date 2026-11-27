import 'dart:async';

import 'package:car_rental_mobile/src/features/payments/domain/payment.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_failure.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_repository.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rental_list_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rentals_changes.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_failure.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_repository.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum RentalDetailPhase { loading, ready, notFound, failure }

enum RentalPaymentPhase { none, loading, loaded, notStarted, failed }

final class RentalDetailState {
  const RentalDetailState({
    this.phase = RentalDetailPhase.loading,
    this.rental,
    this.cancel,
    this.paymentPhase = RentalPaymentPhase.none,
    this.payment,
  });

  final RentalDetailPhase phase;
  final Rental? rental;
  final RentalCancelState? cancel;
  final RentalPaymentPhase paymentPhase;
  final PaymentSummary? payment;

  RentalDetailState copyWith({
    RentalDetailPhase? phase,
    Rental? rental,
    RentalCancelState? cancel,
    bool clearCancel = false,
    RentalPaymentPhase? paymentPhase,
    PaymentSummary? payment,
    bool clearPayment = false,
  }) {
    return RentalDetailState(
      phase: phase ?? this.phase,
      rental: rental ?? this.rental,
      cancel: clearCancel ? null : cancel ?? this.cancel,
      paymentPhase: paymentPhase ?? this.paymentPhase,
      payment: clearPayment ? null : payment ?? this.payment,
    );
  }
}

bool _hasPayment(RentalStatus status) => status != RentalStatus.requested;

class RentalDetailCubit extends Cubit<RentalDetailState> {
  RentalDetailCubit({
    required this._repository,
    required this._payments,
    required this._changes,
    required this.rentalId,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const RentalDetailState()) {
    _subscription = _changes.stream.listen((source) {
      if (!identical(source, this)) unawaited(refresh());
    });
  }

  final RentalRepository _repository;
  final PaymentRepository _payments;
  final RentalsChanges _changes;
  final int rentalId;
  final DateTime Function() _clock;
  late final StreamSubscription<Object?> _subscription;
  int _token = 0;

  DateTime get today => dayOf(_clock());

  Future<void> load() async {
    emit(const RentalDetailState());
    await _fetch(silent: false);
  }

  Future<void> refresh() async {
    if (state.phase == RentalDetailPhase.loading ||
        state.cancel?.step == RentalCancelStep.cancelling) {
      return;
    }
    await _fetch(silent: true, pinCancel: true);
  }

  void requestCancel() {
    final rental = state.rental;
    if (rental == null ||
        !apiAllowsCancel(rental.status) ||
        state.cancel != null) {
      return;
    }
    emit(
      state.copyWith(
        cancel: RentalCancelState(
          rental: rental,
          outcome: _shownOutcome(rental),
        ),
      ),
    );
  }

  void keepRental() {
    final cancel = state.cancel;
    if (cancel == null || cancel.step == RentalCancelStep.cancelling) return;
    emit(state.copyWith(clearCancel: true));
  }

  Future<void> confirmCancel() async {
    final cancel = state.cancel;
    final rental = state.rental;
    if (cancel == null ||
        rental == null ||
        cancel.step == RentalCancelStep.cancelling) {
      return;
    }
    emit(
      state.copyWith(
        cancel: RentalCancelState(
          rental: rental,
          step: RentalCancelStep.cancelling,
          outcome: cancel.outcome,
        ),
      ),
    );
    RentalFailure? failure;
    Rental? updated;
    try {
      final fresh = await _repository.rental(rentalId);
      if (!apiAllowsCancel(fresh.status)) {
        if (isClosed) return;
        emit(
          RentalDetailState(
            phase: RentalDetailPhase.ready,
            rental: fresh,
            paymentPhase: state.paymentPhase,
            payment: state.payment,
            cancel: RentalCancelState(
              rental: fresh,
              step: RentalCancelStep.failed,
              failure: const RentalCancelNotAllowedFailure(),
            ),
          ),
        );
        _changes.notify(source: this);
        return;
      }
      final freshPayment = await _readPayment(fresh);
      final outcome = cancelOutcomeFor(fresh.status, freshPayment?.status);
      if (outcome != cancel.outcome) {
        if (isClosed) return;
        emit(
          RentalDetailState(
            phase: RentalDetailPhase.ready,
            rental: fresh,
            paymentPhase: _hasPayment(fresh.status)
                ? (freshPayment == null
                      ? RentalPaymentPhase.notStarted
                      : RentalPaymentPhase.loaded)
                : RentalPaymentPhase.none,
            payment: freshPayment,
            cancel: RentalCancelState(rental: fresh, outcome: outcome),
          ),
        );
        return;
      }
      updated = await _repository.cancelRental(rentalId);
    } on RentalNotFoundFailure {
      if (isClosed) return;
      emit(const RentalDetailState(phase: RentalDetailPhase.notFound));
      return;
    } on RentalFailure catch (error) {
      failure = error;
    } on Object {
      failure = const RentalUnknownFailure();
    }
    if (isClosed) return;
    if (failure != null) {
      emit(
        state.copyWith(
          cancel: RentalCancelState(
            rental: rental,
            step: RentalCancelStep.failed,
            failure: failure,
            outcome: cancel.outcome,
          ),
        ),
      );
      unawaited(_fetch(silent: true, keepCancel: true));
      return;
    }
    _changes.notify(source: this);
    emit(state.copyWith(rental: updated ?? rental, clearCancel: true));
    await _fetch(silent: true);
  }

  CancelPaymentOutcome _shownOutcome(Rental rental) {
    final status = switch (state.paymentPhase) {
      RentalPaymentPhase.loaded => state.payment?.status,
      RentalPaymentPhase.notStarted => null,
      _ => rental.paymentStatus,
    };
    return cancelOutcomeFor(rental.status, status);
  }

  Future<PaymentSummary?> _readPayment(Rental rental) async {
    if (!_hasPayment(rental.status)) return null;
    try {
      return await _payments.getPayment(rentalId);
    } on PaymentNotFoundFailure {
      return null;
    }
  }

  Future<void> _fetch({
    required bool silent,
    bool keepCancel = false,
    bool pinCancel = false,
  }) async {
    final token = ++_token;
    try {
      final rental = await _repository.rental(rentalId);
      if (isClosed || token != _token) return;
      final hasPayment = _hasPayment(rental.status);
      final known = silent ? state.payment : null;
      emit(
        RentalDetailState(
          phase: RentalDetailPhase.ready,
          rental: rental,
          cancel: pinCancel
              ? state.cancel
              : keepCancel && state.cancel?.rental.status == rental.status
              ? state.cancel
              : null,
          paymentPhase: !hasPayment
              ? RentalPaymentPhase.none
              : known != null
              ? RentalPaymentPhase.loaded
              : RentalPaymentPhase.loading,
          payment: hasPayment ? known : null,
        ),
      );
      if (hasPayment) await _fetchPayment(token);
    } on RentalNotFoundFailure {
      if (isClosed || token != _token) return;
      emit(const RentalDetailState(phase: RentalDetailPhase.notFound));
    } on Object {
      if (isClosed || token != _token) return;
      if (silent && state.rental != null) return;
      emit(const RentalDetailState(phase: RentalDetailPhase.failure));
    }
  }

  Future<void> _fetchPayment(int token) async {
    try {
      final summary = await _payments.getPayment(rentalId);
      if (isClosed || token != _token) return;
      emit(
        state.copyWith(
          paymentPhase: RentalPaymentPhase.loaded,
          payment: summary,
        ),
      );
    } on PaymentNotFoundFailure {
      if (isClosed || token != _token) return;
      emit(
        state.copyWith(
          paymentPhase: RentalPaymentPhase.notStarted,
          clearPayment: true,
        ),
      );
    } on Object {
      if (isClosed || token != _token) return;
      if (state.payment != null) return;
      emit(state.copyWith(paymentPhase: RentalPaymentPhase.failed));
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
