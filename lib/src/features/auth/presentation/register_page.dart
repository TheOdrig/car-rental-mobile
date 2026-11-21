import 'package:car_rental_mobile/src/features/auth/application/register_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/domain/registration_data.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/auth_issue_text.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/register_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RegisterPage extends StatelessWidget {
  const RegisterPage({required this.onLogin, super.key});

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RegisterCubit>();
    return BlocBuilder<RegisterCubit, RegisterState>(
      builder: (context, state) {
        return RegisterScreen(
          state: RegisterViewState(
            status: switch (state.phase) {
              RegisterPhase.idle => RegisterStatus.idle,
              RegisterPhase.submitting => RegisterStatus.submitting,
              RegisterPhase.conflict => RegisterStatus.conflict,
              RegisterPhase.failure => RegisterStatus.failure,
            },
            usernameError: issueText(state.usernameIssue, IssueField.username),
            emailError: issueText(state.emailIssue, IssueField.email),
            passwordError: issueText(state.passwordIssue, IssueField.password),
          ),
          onSubmit: (form) => cubit.submit(
            RegistrationData(
              username: form.username,
              email: form.email,
              password: form.password,
              firstName: form.firstName,
              lastName: form.lastName,
            ),
          ),
          onLogin: onLogin,
          onDismissError: cubit.dismissError,
        );
      },
    );
  }
}
