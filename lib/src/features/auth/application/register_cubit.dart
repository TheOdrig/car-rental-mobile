import 'package:car_rental_mobile/src/features/auth/application/field_issue.dart';
import 'package:car_rental_mobile/src/features/auth/application/session_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_failure.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_repository.dart';
import 'package:car_rental_mobile/src/features/auth/domain/registration_data.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum RegisterPhase { idle, submitting, conflict, failure }

final class RegisterState {
  const RegisterState({
    this.phase = RegisterPhase.idle,
    this.usernameIssue,
    this.emailIssue,
    this.passwordIssue,
  });

  final RegisterPhase phase;
  final FieldIssue? usernameIssue;
  final FieldIssue? emailIssue;
  final FieldIssue? passwordIssue;
}

class RegisterCubit extends Cubit<RegisterState> {
  RegisterCubit({required this._repository, required this._session})
    : super(const RegisterState());

  final AuthRepository _repository;
  final SessionCubit _session;

  Future<void> submit(RegistrationData data) async {
    if (state.phase == RegisterPhase.submitting) return;
    final cleaned = RegistrationData(
      username: data.username.trim(),
      email: data.email.trim(),
      password: data.password,
      firstName: data.firstName?.trim(),
      lastName: data.lastName?.trim(),
    );
    final usernameIssue = validateUsername(cleaned.username);
    final emailIssue = validateEmail(cleaned.email);
    final passwordIssue = validateNewPassword(cleaned.password);
    if (usernameIssue != null || emailIssue != null || passwordIssue != null) {
      emit(
        RegisterState(
          usernameIssue: usernameIssue,
          emailIssue: emailIssue,
          passwordIssue: passwordIssue,
        ),
      );
      return;
    }
    emit(const RegisterState(phase: RegisterPhase.submitting));
    try {
      final profile = await _repository.register(cleaned);
      if (isClosed) return;
      emit(const RegisterState());
      _session.signIn(profile);
    } on UserAlreadyExistsFailure {
      _emitFailure(const RegisterState(phase: RegisterPhase.conflict));
    } on ValidationFailure catch (failure) {
      _emitFailure(_fromValidation(failure));
    } on Object {
      _emitFailure(const RegisterState(phase: RegisterPhase.failure));
    }
  }

  void dismissError() {
    if (!isClosed) emit(const RegisterState());
  }

  RegisterState _fromValidation(ValidationFailure failure) {
    final errors = failure.fieldErrors;
    final username = errors['username'];
    final email = errors['email'];
    final password = errors['password'];
    if (username == null && email == null && password == null) {
      return const RegisterState(phase: RegisterPhase.failure);
    }
    return RegisterState(
      usernameIssue: username == null ? null : FieldIssue.server(username),
      emailIssue: email == null ? null : FieldIssue.server(email),
      passwordIssue: password == null ? null : FieldIssue.server(password),
    );
  }

  void _emitFailure(RegisterState next) {
    if (!isClosed) emit(next);
  }
}
