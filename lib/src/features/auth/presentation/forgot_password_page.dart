import 'package:car_rental_mobile/src/features/auth/application/forgot_password_cubit.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/auth_issue_text.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/forgot_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ForgotPasswordPage extends StatelessWidget {
  const ForgotPasswordPage({required this.onBackToLogin, super.key});

  final VoidCallback onBackToLogin;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ForgotPasswordCubit>();
    return BlocBuilder<ForgotPasswordCubit, ForgotPasswordState>(
      builder: (context, state) {
        return ForgotPasswordScreen(
          state: ForgotPasswordViewState(
            status: switch (state.phase) {
              ForgotPasswordPhase.idle => ForgotPasswordStatus.idle,
              ForgotPasswordPhase.submitting => ForgotPasswordStatus.submitting,
              ForgotPasswordPhase.sent => ForgotPasswordStatus.sent,
              ForgotPasswordPhase.rateLimited =>
                ForgotPasswordStatus.rateLimited,
              ForgotPasswordPhase.failure => ForgotPasswordStatus.failure,
            },
            emailError: issueText(state.emailIssue, IssueField.email),
            sentTo: state.sentTo,
            retryAfterSeconds: state.retryAfterSeconds,
          ),
          onSubmit: cubit.submit,
          onSendAnother: cubit.reset,
          onBackToLogin: onBackToLogin,
          onDismissError: cubit.reset,
        );
      },
    );
  }
}
