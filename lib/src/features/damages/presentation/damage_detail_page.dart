import 'dart:async';

import 'package:car_rental_mobile/src/features/damages/application/damage_detail_cubit.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_detail_screen.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_photo_viewer.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/secure_image.dart';
import 'package:car_rental_mobile/src/shared/presentation/refresh_on_resume.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class DamageDetailPage extends StatelessWidget {
  const DamageDetailPage({
    required this.imageBuilder,
    required this.onBack,
    required this.onDispute,
    required this.onOpenRental,
    super.key,
  });

  final SecureImageBuilder imageBuilder;
  final VoidCallback onBack;
  final VoidCallback onDispute;
  final ValueChanged<int> onOpenRental;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DamageDetailCubit>();
    return RefreshOnResume(
      onResume: () => unawaited(cubit.refresh()),
      child: BlocBuilder<DamageDetailCubit, DamageDetailState>(
        builder: (context, state) {
          return DamageDetailScreen(
            state: DamageDetailViewState(
              status: switch (state.phase) {
                DamageDetailPhase.loading => DamageDetailStatus.loading,
                DamageDetailPhase.ready => DamageDetailStatus.ready,
                DamageDetailPhase.notFound => DamageDetailStatus.notFound,
                DamageDetailPhase.failure => DamageDetailStatus.failure,
              },
              damage: state.damage,
            ),
            imageBuilder: imageBuilder,
            onBack: onBack,
            onRetry: () => unawaited(cubit.load()),
            onRefresh: cubit.refresh,
            onDispute: onDispute,
            onOpenRental: onOpenRental,
            onOpenPhoto: (photo) => unawaited(
              openDamagePhoto(
                context,
                state.damage?.photos ?? [photo],
                photo,
                imageBuilder,
              ),
            ),
          );
        },
      ),
    );
  }
}
