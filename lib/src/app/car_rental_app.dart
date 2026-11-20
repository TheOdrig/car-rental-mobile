import 'package:car_rental_mobile/src/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class CarRentalApp extends StatelessWidget {
  const CarRentalApp({required this.router, super.key});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Car Rental',
      theme: buildAppTheme(),
      darkTheme: buildAppDarkTheme(),
      routerConfig: router,
    );
  }
}
