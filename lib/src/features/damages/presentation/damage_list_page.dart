import 'dart:async';

import 'package:car_rental_mobile/src/features/damages/application/damage_list_cubit.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_list_screen.dart';
import 'package:car_rental_mobile/src/shared/presentation/refresh_on_resume.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class DamageListPage extends StatelessWidget {
  const DamageListPage({
    required this.onBack,
    required this.onOpenDamage,
    required this.onDispute,
    super.key,
  });

  final VoidCallback onBack;
  final ValueChanged<int> onOpenDamage;
  final ValueChanged<int> onDispute;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DamageListCubit>();
    return RefreshOnResume(
      onResume: () => unawaited(cubit.refresh()),
      child: BlocBuilder<DamageListCubit, DamageListState>(
        builder: (context, state) {
          return DamageListScreen(
            state: DamageListViewState(
              status: switch (state.phase) {
                DamageListPhase.loading => DamageListStatus.loading,
                DamageListPhase.ready => DamageListStatus.ready,
                DamageListPhase.failure => DamageListStatus.failure,
              },
              damages: state.damages,
            ),
            onBack: onBack,
            onRetry: () => unawaited(cubit.load()),
            onRefresh: cubit.refresh,
            onOpenDamage: onOpenDamage,
            onDispute: (DamageReport damage) => onDispute(damage.id),
          );
        },
      ),
    );
  }
}
