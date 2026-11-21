import 'dart:async';

import 'package:car_rental_mobile/src/features/damages/application/damages_changes.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_failure.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum DamageDetailPhase { loading, ready, notFound, failure }

final class DamageDetailState {
  const DamageDetailState({
    this.phase = DamageDetailPhase.loading,
    this.damage,
  });

  final DamageDetailPhase phase;
  final DamageReport? damage;
}

class DamageDetailCubit extends Cubit<DamageDetailState> {
  DamageDetailCubit({
    required this._repository,
    required DamagesChanges changes,
    required this.damageId,
  }) : super(const DamageDetailState()) {
    _subscription = changes.stream.listen((_) => unawaited(refresh()));
  }

  final DamageRepository _repository;
  final int damageId;
  late final StreamSubscription<Object?> _subscription;
  int _token = 0;

  Future<void> load() async {
    emit(const DamageDetailState());
    await _fetch(silent: false);
  }

  Future<void> refresh() async {
    if (state.phase == DamageDetailPhase.loading) return;
    await _fetch(silent: true);
  }

  Future<void> _fetch({required bool silent}) async {
    final token = ++_token;
    try {
      final damage = await _repository.damage(damageId);
      if (isClosed || token != _token) return;
      emit(DamageDetailState(phase: DamageDetailPhase.ready, damage: damage));
    } on DamageNotFoundFailure {
      if (isClosed || token != _token) return;
      emit(const DamageDetailState(phase: DamageDetailPhase.notFound));
    } on Object {
      if (isClosed || token != _token) return;
      if (silent && state.phase == DamageDetailPhase.ready) return;
      emit(const DamageDetailState(phase: DamageDetailPhase.failure));
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
