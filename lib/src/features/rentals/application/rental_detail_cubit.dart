import 'dart:async';

import 'package:car_rental_mobile/src/features/rentals/application/rental_list_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rentals_changes.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_failure.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_repository.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum RentalDetailPhase { loading, ready, notFound, failure }

final class RentalDetailState {
  const RentalDetailState({
    this.phase = RentalDetailPhase.loading,
    this.rental,
    this.cancel,
  });

  final RentalDetailPhase phase;
  final Rental? rental;
  final RentalCancelState? cancel;
}

class RentalDetailCubit extends Cubit<RentalDetailState> {
  RentalDetailCubit({
    required this._repository,
    required this._changes,
    required this.rentalId,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const RentalDetailState());

  final RentalRepository _repository;
  final RentalsChanges _changes;
  final int rentalId;
  final DateTime Function() _clock;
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
    await _fetch(silent: true);
  }

  void requestCancel() {
    final rental = state.rental;
    if (rental == null ||
        !canCancelFromApp(rental.status) ||
        state.cancel != null) {
      return;
    }
    emit(
      RentalDetailState(
        phase: state.phase,
        rental: rental,
        cancel: RentalCancelState(rental: rental),
      ),
    );
  }

  void keepRental() {
    final cancel = state.cancel;
    if (cancel == null || cancel.step == RentalCancelStep.cancelling) return;
    emit(RentalDetailState(phase: state.phase, rental: state.rental));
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
      RentalDetailState(
        phase: state.phase,
        rental: rental,
        cancel: RentalCancelState(
          rental: rental,
          step: RentalCancelStep.cancelling,
        ),
      ),
    );
    RentalFailure? failure;
    Rental? updated;
    try {
      final fresh = await _repository.rental(rentalId);
      if (!canCancelFromApp(fresh.status)) {
        if (isClosed) return;
        emit(
          RentalDetailState(
            phase: RentalDetailPhase.ready,
            rental: fresh,
            cancel: RentalCancelState(
              rental: fresh,
              step: RentalCancelStep.failed,
              failure: const RentalCancelNotAllowedFailure(),
            ),
          ),
        );
        _changes.notify();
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
        RentalDetailState(
          phase: state.phase,
          rental: rental,
          cancel: RentalCancelState(
            rental: rental,
            step: RentalCancelStep.failed,
            failure: failure,
          ),
        ),
      );
      unawaited(_fetch(silent: true, keepCancel: true));
      return;
    }
    _changes.notify();
    emit(RentalDetailState(phase: state.phase, rental: updated ?? rental));
    await _fetch(silent: true);
  }

  Future<void> _fetch({required bool silent, bool keepCancel = false}) async {
    final token = ++_token;
    try {
      final rental = await _repository.rental(rentalId);
      if (isClosed || token != _token) return;
      emit(
        RentalDetailState(
          phase: RentalDetailPhase.ready,
          rental: rental,
          cancel: keepCancel && canCancelFromApp(rental.status)
              ? state.cancel
              : null,
        ),
      );
    } on RentalNotFoundFailure {
      if (isClosed || token != _token) return;
      emit(const RentalDetailState(phase: RentalDetailPhase.notFound));
    } on Object {
      if (isClosed || token != _token) return;
      if (silent && state.rental != null) return;
      emit(const RentalDetailState(phase: RentalDetailPhase.failure));
    }
  }
}
