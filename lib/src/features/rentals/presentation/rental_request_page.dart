import 'dart:async';

import 'package:car_rental_mobile/src/features/rentals/application/rental_request_cubit.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/refresh_on_resume.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_request_screen.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_view_mappers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RentalRequestPage extends StatelessWidget {
  const RentalRequestPage({
    required this.onBack,
    required this.onBrowseCars,
    required this.onChooseDifferentDates,
    required this.onOpenRentals,
    required this.onViewRental,
    required this.onReturnHome,
    super.key,
  });

  final VoidCallback onBack;
  final VoidCallback onBrowseCars;
  final VoidCallback onChooseDifferentDates;
  final VoidCallback onOpenRentals;
  final ValueChanged<int> onViewRental;
  final VoidCallback onReturnHome;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RentalRequestCubit>();
    return RefreshOnResume(
      onResume: () => unawaited(cubit.reconcile()),
      child: BlocBuilder<RentalRequestCubit, RentalRequestState>(
        builder: (context, state) {
          final success = state.submit == RentalSubmitStep.success;
          return PopScope(
            canPop: !success,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop && success) onReturnHome();
            },
            child: RentalRequestScreen(
              state: requestViewState(state),
              onBack: onBack,
              onNotesChanged: cubit.setNotes,
              onSubmit: () => unawaited(cubit.submit()),
              onRetry: () => unawaited(cubit.load()),
              onBrowseCars: onBrowseCars,
              onChooseDifferentDates: onChooseDifferentDates,
              onOpenRentals: onOpenRentals,
              onCheckAgain: () => unawaited(cubit.reconcile()),
              onViewBooking: () {
                final id = state.createdRental?.id;
                if (id != null) onViewRental(id);
              },
              onReturnHome: onReturnHome,
            ),
          );
        },
      ),
    );
  }
}
