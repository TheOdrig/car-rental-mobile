import 'dart:async';

import 'package:car_rental_mobile/src/features/rentals/application/rental_detail_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_cancel_dialog.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_detail_screen.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_view_mappers.dart';
import 'package:car_rental_mobile/src/shared/presentation/periodic_refresh.dart';
import 'package:car_rental_mobile/src/shared/presentation/refresh_on_resume.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RentalDetailPage extends StatelessWidget {
  const RentalDetailPage({
    required this.payEnabled,
    required this.onBack,
    required this.onOpenRentals,
    required this.onBrowseCars,
    required this.onOpenCar,
    required this.onPay,
    super.key,
  });

  final bool payEnabled;
  final VoidCallback onBack;
  final VoidCallback onOpenRentals;
  final VoidCallback onBrowseCars;
  final ValueChanged<int> onOpenCar;
  final ValueChanged<Rental> onPay;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RentalDetailCubit>();
    return RefreshOnResume(
      onResume: () => unawaited(cubit.refresh()),
      child: BlocBuilder<RentalDetailCubit, RentalDetailState>(
        builder: (context, state) {
          final waiting = state.rental?.status.waitsOnAdmin ?? false;
          return PeriodicRefresh(
            active: waiting && state.cancel == null,
            onTick: () => unawaited(cubit.refresh()),
            child: RentalDetailScreen(
              state: RentalDetailViewState(
                today: cubit.today,
                status: switch (state.phase) {
                  RentalDetailPhase.loading => RentalDetailStatus.loading,
                  RentalDetailPhase.ready => RentalDetailStatus.ready,
                  RentalDetailPhase.notFound => RentalDetailStatus.notFound,
                  RentalDetailPhase.failure => RentalDetailStatus.failure,
                },
                rental: state.rental,
                payment: rentalPaymentInfo(state),
                cancelDialog: cancelDialogState(
                  state.cancel,
                  CancelDialogVariant.detail,
                ),
              ),
              payEnabled: payEnabled,
              cancelConfirmedEnabled: true,
              onBack: onBack,
              onRetry: () => unawaited(cubit.load()),
              onOpenRentals: onOpenRentals,
              onBrowseCars: onBrowseCars,
              onCancel: cubit.requestCancel,
              onKeepRental: cubit.keepRental,
              onConfirmCancel: () => unawaited(cubit.confirmCancel()),
              onPay: () {
                final rental = state.rental;
                if (rental != null) onPay(rental);
              },
              onOpenCar: onOpenCar,
              onRefresh: cubit.refresh,
            ),
          );
        },
      ),
    );
  }
}
