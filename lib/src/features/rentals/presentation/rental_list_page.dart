import 'dart:async';

import 'package:car_rental_mobile/src/features/rentals/application/rental_list_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_cancel_dialog.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_list_screen.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_view_mappers.dart';
import 'package:car_rental_mobile/src/shared/presentation/periodic_refresh.dart';
import 'package:car_rental_mobile/src/shared/presentation/refresh_on_resume.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RentalListPage extends StatelessWidget {
  const RentalListPage({
    required this.payEnabled,
    required this.onBrowseCars,
    required this.onOpenRental,
    required this.onOpenCar,
    required this.onPay,
    super.key,
  });

  final bool payEnabled;
  final VoidCallback onBrowseCars;
  final ValueChanged<int> onOpenRental;
  final ValueChanged<int> onOpenCar;
  final ValueChanged<Rental> onPay;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RentalListCubit>();
    return RefreshOnResume(
      onResume: () => unawaited(cubit.refresh()),
      child: BlocBuilder<RentalListCubit, RentalListState>(
        builder: (context, state) {
          return PeriodicRefresh(
            active: state.rentals.any((rental) => rental.status.waitsOnAdmin),
            onTick: () => unawaited(cubit.refresh()),
            child: RentalListScreen(
              state: RentalListViewState(
                today: cubit.today,
                status: switch (state.phase) {
                  RentalListPhase.loading => RentalListStatus.loading,
                  RentalListPhase.ready => RentalListStatus.ready,
                  RentalListPhase.failure => RentalListStatus.failure,
                },
                rentals: state.rentals,
                tab: state.tab,
                cancelDialog: cancelDialogState(
                  state.cancel,
                  CancelDialogVariant.list,
                ),
              ),
              payEnabled: payEnabled,
              onTabChanged: cubit.selectTab,
              onRetry: () => unawaited(cubit.load()),
              onBrowseCars: onBrowseCars,
              onOpenRental: (rental) => onOpenRental(rental.id),
              onAction: (action, rental) {
                switch (action) {
                  case RentalAction.view:
                    onOpenRental(rental.id);
                  case RentalAction.cancel:
                    cubit.requestCancel(rental);
                  case RentalAction.pay:
                    onPay(rental);
                  case RentalAction.bookAgain:
                    final carId = rental.car?.id;
                    if (carId != null) onOpenCar(carId);
                }
              },
              onKeepRental: cubit.keepRental,
              onConfirmCancel: () => unawaited(cubit.confirmCancel()),
              onRefresh: cubit.refresh,
            ),
          );
        },
      ),
    );
  }
}
