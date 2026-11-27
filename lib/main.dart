import 'dart:async';

import 'package:car_rental_mobile/src/app/app_config.dart';
import 'package:car_rental_mobile/src/app/car_rental_app.dart';
import 'package:car_rental_mobile/src/app/composition.dart';
import 'package:car_rental_mobile/src/app/router.dart';
import 'package:car_rental_mobile/src/diagnostics/bootstrap_diagnostics.dart';
import 'package:car_rental_mobile/src/diagnostics/local_diagnostics.dart';
import 'package:car_rental_mobile/src/diagnostics/startup_error_app.dart';
import 'package:car_rental_mobile/src/features/auth/application/session_cubit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

void main() {
  final bridge = BootstrapDiagnostics(LocalDiagnostics())..install();
  bridge.run(() => _start(bridge));
}

void _start(BootstrapDiagnostics bridge) {
  WidgetsFlutterBinding.ensureInitialized();
  final AppConfig config;
  try {
    config = AppConfig.fromEnvironment();
  } on FormatException catch (error, stack) {
    bridge.recordBootstrapFailure(error, stack);
    runApp(StartupErrorApp(detail: kReleaseMode ? null : error.message));
    return;
  }
  bridge.diagnostics.record(DiagnosticEvent.applicationStarted);
  registerDependencies(sl, config: config);
  final session = sl<SessionCubit>();
  final router = buildRouter(session: session);
  runApp(CarRentalApp(router: router, session: session));
  unawaited(session.restore());
}
