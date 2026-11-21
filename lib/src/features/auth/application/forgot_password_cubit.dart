import 'package:car_rental_mobile/src/features/auth/application/field_issue.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_failure.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum ForgotPasswordPhase { idle, submitting, sent, rateLimited, failure }

final class ForgotPasswordState {
  const ForgotPasswordState({
    this.phase = ForgotPasswordPhase.idle,
    this.emailIssue,
    this.sentTo,
    this.retryAfterSeconds,
  });

  final ForgotPasswordPhase phase;
  final FieldIssue? emailIssue;
  final String? sentTo;
  final int? retryAfterSeconds;
}

class ForgotPasswordCubit extends Cubit<ForgotPasswordState> {
  ForgotPasswordCubit({required this._repository})
    : super(const ForgotPasswordState());

  final AuthRepository _repository;

  Future<void> submit(String email) async {
    if (state.phase == ForgotPasswordPhase.submitting) return;
    final address = email.trim();
    final issue = validateEmail(address);
    if (issue != null) {
      emit(ForgotPasswordState(emailIssue: issue));
      return;
    }
    emit(const ForgotPasswordState(phase: ForgotPasswordPhase.submitting));
    try {
      await _repository.forgotPassword(address);
      _emitIfOpen(
        ForgotPasswordState(phase: ForgotPasswordPhase.sent, sentTo: address),
      );
    } on RateLimitedFailure catch (failure) {
      _emitIfOpen(
        ForgotPasswordState(
          phase: ForgotPasswordPhase.rateLimited,
          retryAfterSeconds: failure.retryAfterSeconds,
        ),
      );
    } on ValidationFailure {
      _emitIfOpen(
        const ForgotPasswordState(emailIssue: FieldIssue.invalidEmail()),
      );
    } on Object {
      _emitIfOpen(
        const ForgotPasswordState(phase: ForgotPasswordPhase.failure),
      );
    }
  }

  void reset() => _emitIfOpen(const ForgotPasswordState());

  void _emitIfOpen(ForgotPasswordState next) {
    if (!isClosed) emit(next);
  }
}
