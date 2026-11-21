import 'dart:async';

import 'package:car_rental_mobile/src/app/app_config.dart';
import 'package:car_rental_mobile/src/app/car_rental_app.dart';
import 'package:car_rental_mobile/src/app/composition.dart';
import 'package:car_rental_mobile/src/app/router.dart';
import 'package:car_rental_mobile/src/features/auth/application/session_cubit.dart';
import 'package:flutter/widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  registerDependencies(sl, config: config);
  final session = sl<SessionCubit>();
  final router = buildRouter(session: session);
  runApp(CarRentalApp(router: router, session: session));
  unawaited(session.restore());
}
