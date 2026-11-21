import 'dart:async';

import 'package:car_rental_mobile/src/features/profile/domain/profile_failure.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_repository.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_rules.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum PasswordResult { none, succeeded, incorrectCurrent, rejected, failed }

@immutable
class ChangePasswordState {
  const ChangePasswordState({
    this.submitting = false,
    this.issues = const PasswordIssues(),
    this.result = PasswordResult.none,
    this.message,
  });

  final bool submitting;
  final PasswordIssues issues;
  final PasswordResult result;
  final String? message;

  bool get succeeded => result == PasswordResult.succeeded;
}

class ChangePasswordCubit extends Cubit<ChangePasswordState> {
  ChangePasswordCubit({
    required this._repository,
    required this._signOut,
    required this._sessionEpoch,
    this.successHold = const Duration(milliseconds: 1600),
  }) : super(const ChangePasswordState());

  final ProfileRepository _repository;
  final Future<void> Function() _signOut;
  final int Function() _sessionEpoch;
  final Duration successHold;

  Future<void> submit({
    required String current,
    required String next,
    required String confirm,
  }) async {
    if (state.submitting || state.succeeded) return;
    final issues = checkPasswordChange(
      current: current,
      next: next,
      confirm: confirm,
    );
    if (!issues.isEmpty) {
      emit(ChangePasswordState(issues: issues));
      return;
    }
    emit(const ChangePasswordState(submitting: true));
    try {
      await _repository.changePassword(current: current, next: next);
    } on PasswordIncorrectFailure {
      _finish(
        const ChangePasswordState(result: PasswordResult.incorrectCurrent),
      );
      return;
    } on PasswordRejectedFailure catch (failure) {
      _finish(
        ChangePasswordState(
          result: PasswordResult.rejected,
          message: failure.message,
        ),
      );
      return;
    } on Object {
      _finish(const ChangePasswordState(result: PasswordResult.failed));
      return;
    }
    if (isClosed) return;
    emit(const ChangePasswordState(result: PasswordResult.succeeded));
    final epoch = _sessionEpoch();
    await Future<void>.delayed(successHold);
    if (_sessionEpoch() != epoch) return;
    await _signOut();
  }

  void _finish(ChangePasswordState next) {
    if (!isClosed) emit(next);
  }
}
