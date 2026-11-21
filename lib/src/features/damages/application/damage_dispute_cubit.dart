import 'dart:async';

import 'package:car_rental_mobile/src/features/damages/application/damages_changes.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_failure.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_repository.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_rules.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum DisputePhase { idle, submitting, succeeded }

@immutable
class DamageDisputeState {
  const DamageDisputeState({
    this.phase = DisputePhase.idle,
    this.issues = const DisputeIssues(),
    this.failed = false,
    this.message,
  });

  final DisputePhase phase;
  final DisputeIssues issues;
  final bool failed;
  final String? message;

  bool get submitting => phase == DisputePhase.submitting;
}

class DamageDisputeCubit extends Cubit<DamageDisputeState> {
  DamageDisputeCubit({
    required this._repository,
    required this._changes,
    required this.damageId,
  }) : super(const DamageDisputeState());

  final DamageRepository _repository;
  final DamagesChanges _changes;
  final int damageId;

  Future<void> submit({
    required String reason,
    required String comments,
  }) async {
    if (state.phase != DisputePhase.idle) return;
    final issues = checkDispute(reason: reason, comments: comments);
    if (!issues.isEmpty) {
      emit(DamageDisputeState(issues: issues));
      return;
    }
    emit(const DamageDisputeState(phase: DisputePhase.submitting));
    try {
      await _repository.dispute(damageId, reason: reason, comments: comments);
    } on DamageDisputeRejectedFailure catch (failure) {
      _changes.notify(source: this);
      _fail(failure.message);
      return;
    } on DamageUncertainFailure {
      await _reconcile();
      return;
    } on DamageValidationFailure catch (failure) {
      _fail(failure.message);
      return;
    } on Object {
      _fail(null);
      return;
    }
    _succeed();
  }

  Future<void> _reconcile() async {
    final DamageReport? fresh;
    try {
      fresh = await _repository.damage(damageId);
    } on Object {
      _fail(null);
      return;
    }
    if (fresh.status == DamageStatus.disputed ||
        fresh.status == DamageStatus.resolved) {
      _succeed();
      return;
    }
    _changes.notify(source: this);
    _fail(null);
  }

  void _succeed() {
    if (isClosed) return;
    emit(const DamageDisputeState(phase: DisputePhase.succeeded));
    _changes.notify(source: this);
  }

  void _fail(String? message) {
    if (isClosed) return;
    emit(DamageDisputeState(failed: true, message: message));
  }
}
