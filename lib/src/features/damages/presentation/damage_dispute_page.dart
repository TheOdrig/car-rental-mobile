import 'dart:async';

import 'package:car_rental_mobile/src/features/damages/application/damage_dispute_cubit.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_dispute_screen.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damages_copy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class DamageDisputePage extends StatelessWidget {
  const DamageDisputePage({
    required this.onCancel,
    required this.onDone,
    super.key,
  });

  final VoidCallback onCancel;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DamageDisputeCubit>();
    return BlocBuilder<DamageDisputeCubit, DamageDisputeState>(
      builder: (context, state) {
        return DamageDisputeScreen(
          state: DamageDisputeViewState(
            phase: switch (state.phase) {
              DisputePhase.idle => DamageDisputePhase.idle,
              DisputePhase.submitting => DamageDisputePhase.submitting,
              DisputePhase.succeeded => DamageDisputePhase.succeeded,
            },
            reasonError: disputeIssueText(state.issues.reason),
            commentsError: disputeIssueText(state.issues.comments),
            failureMessage: state.failed
                ? state.message ?? DamagesCopy.unexpectedError
                : null,
          ),
          onCancel: onCancel,
          onSubmit: (form) => unawaited(
            cubit.submit(reason: form.reason, comments: form.comments),
          ),
          onDone: onDone,
        );
      },
    );
  }
}
