import 'package:car_rental_mobile/src/features/auth/application/field_issue.dart';
import 'package:car_rental_mobile/src/features/auth/application/session_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_failure.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum LoginPhase { idle, submitting, invalidCredentials, rateLimited, failure }

final class LoginState {
  const LoginState({
    this.phase = LoginPhase.idle,
    this.retryAfterSeconds,
    this.usernameIssue,
    this.passwordIssue,
  });

  final LoginPhase phase;
  final int? retryAfterSeconds;
  final FieldIssue? usernameIssue;
  final FieldIssue? passwordIssue;
}

class LoginCubit extends Cubit<LoginState> {
  LoginCubit({required this._repository, required this._session})
    : super(const LoginState());

  final AuthRepository _repository;
  final SessionCubit _session;

  Future<void> submit(String username, String password) async {
    if (state.phase == LoginPhase.submitting) return;
    final usernameIssue = validateRequired(username);
    final passwordIssue = validateRequired(password);
    if (usernameIssue != null || passwordIssue != null) {
      emit(
        LoginState(usernameIssue: usernameIssue, passwordIssue: passwordIssue),
      );
      return;
    }
    emit(const LoginState(phase: LoginPhase.submitting));
    try {
      final profile = await _repository.login(
        username: username.trim(),
        password: password,
      );
      if (isClosed) return;
      emit(const LoginState());
      _session.signIn(profile);
    } on RateLimitedFailure catch (failure) {
      _emitFailure(
        LoginState(
          phase: LoginPhase.rateLimited,
          retryAfterSeconds: failure.retryAfterSeconds,
        ),
      );
    } on InvalidCredentialsFailure {
      _emitFailure(const LoginState(phase: LoginPhase.invalidCredentials));
    } on ValidationFailure {
      _emitFailure(const LoginState(phase: LoginPhase.invalidCredentials));
    } on Object {
      _emitFailure(const LoginState(phase: LoginPhase.failure));
    }
  }

  void dismissError() {
    if (!isClosed) emit(const LoginState());
  }

  void _emitFailure(LoginState next) {
    if (!isClosed) emit(next);
  }
}
