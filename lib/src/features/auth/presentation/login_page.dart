import 'package:car_rental_mobile/src/features/auth/application/login_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/auth_issue_text.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({
    required this.onForgotPassword,
    required this.onCreateAccount,
    super.key,
  });

  final VoidCallback onForgotPassword;
  final VoidCallback onCreateAccount;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LoginCubit>();
    return BlocBuilder<LoginCubit, LoginState>(
      builder: (context, state) {
        return LoginScreen(
          state: LoginViewState(
            status: switch (state.phase) {
              LoginPhase.idle => LoginStatus.idle,
              LoginPhase.submitting => LoginStatus.submitting,
              LoginPhase.invalidCredentials => LoginStatus.invalidCredentials,
              LoginPhase.rateLimited => LoginStatus.rateLimited,
              LoginPhase.failure => LoginStatus.failure,
            },
            retryAfterSeconds: state.retryAfterSeconds,
            usernameError: issueText(state.usernameIssue, IssueField.username),
            passwordError: issueText(state.passwordIssue, IssueField.password),
          ),
          onSubmit: cubit.submit,
          onForgotPassword: onForgotPassword,
          onCreateAccount: onCreateAccount,
          onDismissError: cubit.dismissError,
        );
      },
    );
  }
}
