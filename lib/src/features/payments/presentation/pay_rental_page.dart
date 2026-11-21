import 'dart:async';

import 'package:car_rental_mobile/src/features/payments/application/pay_rental_cubit.dart';
import 'package:car_rental_mobile/src/features/payments/presentation/pay_rental_screen.dart';
import 'package:car_rental_mobile/src/features/payments/presentation/pay_rental_view_mappers.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/refresh_on_resume.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PayRentalPage extends StatelessWidget {
  const PayRentalPage({
    required this.onBack,
    required this.onViewRental,
    required this.onMyRentals,
    super.key,
  });

  final VoidCallback onBack;
  final VoidCallback onViewRental;
  final VoidCallback onMyRentals;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PayRentalCubit>();
    return RefreshOnResume(
      onResume: () => unawaited(cubit.refreshStatus()),
      child: BlocBuilder<PayRentalCubit, PayRentalState>(
        builder: (context, state) {
          return PayRentalScreen(
            state: payRentalViewState(state),
            onBack: onBack,
            onPay: () => unawaited(cubit.pay()),
            onTryAgain: () => unawaited(cubit.tryAgain()),
            onRefreshStatus: () => unawaited(cubit.refreshStatus()),
            onViewRental: onViewRental,
            onMyRentals: onMyRentals,
          );
        },
      ),
    );
  }
}
