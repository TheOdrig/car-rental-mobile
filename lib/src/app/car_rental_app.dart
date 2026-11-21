import 'package:car_rental_mobile/src/features/auth/application/session_cubit.dart';
import 'package:car_rental_mobile/src/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class CarRentalApp extends StatelessWidget {
  const CarRentalApp({required this.router, required this.session, super.key});

  final GoRouter router;
  final SessionCubit session;

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: session,
      child: MaterialApp.router(
        title: 'Car Rental',
        theme: buildAppTheme(),
        darkTheme: buildAppDarkTheme(),
        routerConfig: router,
      ),
    );
  }
}
