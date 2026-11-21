import 'dart:async';

import 'package:car_rental_mobile/src/features/profile/application/change_password_cubit.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/change_password_screen.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_copy.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_validation.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_view_state.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

ResultNote? passwordNoteOf(ChangePasswordState state) {
  return switch (state.result) {
    PasswordResult.none => null,
    PasswordResult.succeeded => const ResultNote.success(
      ProfileCopy.passwordChangeSuccess,
    ),
    PasswordResult.incorrectCurrent => const ResultNote.error(
      ProfileCopy.incorrectCurrentMessage,
      title: ProfileCopy.incorrectCurrentTitle,
    ),
    PasswordResult.rejected => ResultNote.error(
      state.message ?? ProfileCopy.unexpectedError,
      title: ProfileCopy.passwordChangeError,
    ),
    PasswordResult.failed => const ResultNote.error(
      ProfileCopy.unexpectedError,
      title: ProfileCopy.passwordChangeError,
    ),
  };
}

class ChangePasswordPage extends StatelessWidget {
  const ChangePasswordPage({required this.onBack, super.key});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ChangePasswordCubit>();
    return BlocBuilder<ChangePasswordCubit, ChangePasswordState>(
      builder: (context, state) {
        return PopScope(
          canPop: !state.succeeded,
          child: ChangePasswordScreen(
            key: ValueKey(state.succeeded),
            state: ChangePasswordViewState(
              submitting: state.submitting,
              currentError: passwordIssueText(state.issues.current),
              newError: passwordIssueText(state.issues.next),
              confirmError: passwordIssueText(state.issues.confirm),
              note: passwordNoteOf(state),
            ),
            onBack: () {
              if (!state.succeeded) onBack();
            },
            onSubmit: (form) => unawaited(
              cubit.submit(
                current: form.current,
                next: form.next,
                confirm: form.confirm,
              ),
            ),
          ),
        );
      },
    );
  }
}
