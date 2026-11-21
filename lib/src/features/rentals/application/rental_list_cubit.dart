import 'dart:async';

import 'package:car_rental_mobile/src/features/rentals/application/rentals_changes.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_failure.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_repository.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum RentalListPhase { loading, ready, failure }

enum RentalCancelStep { confirm, cancelling, failed }

final class RentalCancelState {
  const RentalCancelState({
    required this.rental,
    this.step = RentalCancelStep.confirm,
    this.failure,
  });

  final Rental rental;
  final RentalCancelStep step;
  final RentalFailure? failure;
}

final class RentalListState {
  const RentalListState({
    this.phase = RentalListPhase.loading,
    this.rentals = const [],
    this.tab = RentalTab.all,
    this.cancel,
  });

  final RentalListPhase phase;
  final List<Rental> rentals;
  final RentalTab tab;
  final RentalCancelState? cancel;

  RentalListState copyWith({
    RentalListPhase? phase,
    List<Rental>? rentals,
    RentalTab? tab,
    RentalCancelState? cancel,
    bool clearCancel = false,
  }) {
    return RentalListState(
      phase: phase ?? this.phase,
      rentals: rentals ?? this.rentals,
      tab: tab ?? this.tab,
      cancel: clearCancel ? null : cancel ?? this.cancel,
    );
  }
}

class RentalListCubit extends Cubit<RentalListState> {
  RentalListCubit({
    required this._repository,
    required RentalsChanges changes,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const RentalListState()) {
    _subscription = changes.stream.listen((_) => unawaited(refresh()));
  }

  final RentalRepository _repository;
  final DateTime Function() _clock;
  late final StreamSubscription<void> _subscription;
  int _token = 0;

  DateTime get today => dayOf(_clock());

  Future<void> load() async {
    emit(state.copyWith(phase: RentalListPhase.loading, clearCancel: true));
    await _fetch(silent: false);
  }

  Future<void> refresh() async {
    if (state.phase == RentalListPhase.loading) return;
    await _fetch(silent: true);
  }

  void selectTab(RentalTab tab) => emit(state.copyWith(tab: tab));

  void requestCancel(Rental rental) {
    if (!canCancelFromApp(rental.status) || state.cancel != null) return;
    emit(state.copyWith(cancel: RentalCancelState(rental: rental)));
  }

  void keepRental() {
    final cancel = state.cancel;
    if (cancel == null || cancel.step == RentalCancelStep.cancelling) return;
    emit(state.copyWith(clearCancel: true));
  }

  Future<void> confirmCancel() async {
    final cancel = state.cancel;
    if (cancel == null || cancel.step == RentalCancelStep.cancelling) return;
    emit(
      state.copyWith(
        cancel: RentalCancelState(
          rental: cancel.rental,
          step: RentalCancelStep.cancelling,
        ),
      ),
    );
    try {
      await _repository.cancelRental(cancel.rental.id);
    } on RentalFailure catch (failure) {
      if (isClosed) return;
      emit(
        state.copyWith(
          cancel: RentalCancelState(
            rental: cancel.rental,
            step: RentalCancelStep.failed,
            failure: failure,
          ),
        ),
      );
      unawaited(refresh());
      return;
    } on Object {
      if (isClosed) return;
      emit(
        state.copyWith(
          cancel: RentalCancelState(
            rental: cancel.rental,
            step: RentalCancelStep.failed,
            failure: const RentalUnknownFailure(),
          ),
        ),
      );
      return;
    }
    if (isClosed) return;
    emit(state.copyWith(clearCancel: true));
    await refresh();
  }

  Future<void> _fetch({required bool silent}) async {
    final token = ++_token;
    try {
      final rentals = await _repository.myRentals();
      if (isClosed || token != _token) return;
      emit(state.copyWith(phase: RentalListPhase.ready, rentals: rentals));
    } on Object {
      if (isClosed || token != _token) return;
      if (silent && state.phase == RentalListPhase.ready) return;
      emit(state.copyWith(phase: RentalListPhase.failure));
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
