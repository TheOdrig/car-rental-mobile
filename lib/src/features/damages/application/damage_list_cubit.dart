import 'dart:async';

import 'package:car_rental_mobile/src/features/damages/application/damages_changes.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum DamageListPhase { loading, ready, failure }

final class DamageListState {
  const DamageListState({
    this.phase = DamageListPhase.loading,
    this.damages = const [],
  });

  final DamageListPhase phase;
  final List<DamageReport> damages;
}

class DamageListCubit extends Cubit<DamageListState> {
  DamageListCubit({required this._repository, required DamagesChanges changes})
    : super(const DamageListState()) {
    _subscription = changes.stream.listen((_) => unawaited(refresh()));
  }

  final DamageRepository _repository;
  late final StreamSubscription<Object?> _subscription;
  int _token = 0;

  Future<void> load() async {
    emit(const DamageListState());
    await _fetch(silent: false);
  }

  Future<void> refresh() async {
    if (state.phase == DamageListPhase.loading) return;
    await _fetch(silent: true);
  }

  Future<void> _fetch({required bool silent}) async {
    final token = ++_token;
    try {
      final damages = await _repository.myDamages();
      if (isClosed || token != _token) return;
      emit(DamageListState(phase: DamageListPhase.ready, damages: damages));
    } on Object {
      if (isClosed || token != _token) return;
      if (silent && state.phase == DamageListPhase.ready) return;
      emit(const DamageListState(phase: DamageListPhase.failure));
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
