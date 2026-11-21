import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:car_rental_mobile/src/features/auth/data/auth_api.dart';
import 'package:car_rental_mobile/src/features/auth/data/default_auth_repository.dart';
import 'package:car_rental_mobile/src/features/auth/data/profile_api.dart';
import 'package:car_rental_mobile/src/features/auth/domain/registration_data.dart';
import 'package:car_rental_mobile/src/features/catalog/data/catalog_api.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_search_query.dart';
import 'package:car_rental_mobile/src/features/payments/data/payment_api.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment.dart';
import 'package:car_rental_mobile/src/features/payments/domain/payment_failure.dart';
import 'package:car_rental_mobile/src/features/rentals/data/rental_api.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_draft.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_failure.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:car_rental_mobile/src/network/dio_factory.dart';
import 'package:car_rental_mobile/src/network/session_tokens.dart';

const _adminUsername = 'admin';
const _partialExit = 3;

class _MemoryStore implements TokenStore {
  SessionTokens? tokens;
  int _epoch = 0;

  @override
  int get epoch => _epoch;

  @override
  Future<SessionTokens?> read() async => tokens;

  @override
  Future<void> write(SessionTokens value) async {
    _epoch++;
    tokens = value;
  }

  @override
  Future<bool> rotate(SessionTokens value, {required int expectedEpoch}) async {
    if (_epoch != expectedEpoch) return false;
    tokens = value;
    return true;
  }

  @override
  Future<void> clear() async {
    _epoch++;
    tokens = null;
  }
}

var _failures = 0;

void _check(String label, bool ok, [String detail = '']) {
  if (!ok) _failures++;
  stdout.writeln(
    '${ok ? 'PASS' : 'FAIL'}  $label${detail.isEmpty ? '' : '  ($detail)'}',
  );
}

Future<Object?> _errorOf(Future<Object?> call) async {
  try {
    await call;
    return null;
  } on PaymentFailure catch (failure) {
    return failure;
  } on RentalFailure catch (failure) {
    return failure;
  }
}

DateTime _utcToday() {
  final now = DateTime.now().toUtc();
  return DateTime(now.year, now.month, now.day);
}

DateTime _plusDays(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

String? _webSeedPassword() {
  final file = File('../car-rental-web/e2e-stack/support.ts');
  if (!file.existsSync()) return null;
  final match = RegExp(
    r"ADMIN_PASSWORD\s*=\s*process\.env\.E2E_ADMIN_PASSWORD\s*\?\?\s*'([^']+)'",
  ).firstMatch(file.readAsStringSync());
  return match?.group(1);
}

String? _adminPassword() {
  final fromEnv = Platform.environment['SMOKE_ADMIN_PASSWORD'];
  if (fromEnv != null && fromEnv.isNotEmpty) return fromEnv;
  final fromSeed = _webSeedPassword();
  if (fromSeed != null) return fromSeed;
  if (!stdin.hasTerminal) return null;
  try {
    stdout.write('Seed admin password (input hidden, not stored): ');
    stdin.echoMode = false;
    final line = stdin.readLineSync();
    stdin.echoMode = true;
    stdout.writeln();
    return line == null || line.isEmpty ? null : line;
  } on StdinException {
    stdout.writeln();
    return null;
  }
}

Future<Rental> _requestRental(
  RentalApi rentals,
  CatalogApi catalog,
  List<int> offsets,
  Set<int> usedCars,
) async {
  final cars = await catalog.searchCars(const CarSearchQuery(size: 10));
  final today = _utcToday();
  for (final car in cars.cars) {
    if (usedCars.contains(car.id)) continue;
    for (final offset in offsets) {
      try {
        await catalog.pricePreview(
          carId: car.id,
          start: _plusDays(today, offset),
          end: _plusDays(today, offset + 2),
        );
      } on Object {
        continue;
      }
      try {
        final rental = await rentals.requestRental(
          RentalDraft(
            carId: car.id,
            startDate: _plusDays(today, offset),
            endDate: _plusDays(today, offset + 2),
          ),
        );
        usedCars.add(car.id);
        return rental;
      } on RentalDatesUnavailableFailure {
        continue;
      }
    }
  }
  stdout.writeln('FAIL  no car accepted a request');
  exit(1);
}

Future<void> main(List<String> args) async {
  final base = Uri.parse(args.isEmpty ? 'http://127.0.0.1:8082' : args.first);
  const loopback = {'127.0.0.1', 'localhost', '::1'};
  if (!loopback.contains(base.host)) {
    stderr.writeln('Refusing a non-loopback host: $base');
    exit(2);
  }
  stdout.writeln(
    'This script creates a synthetic account and rentals on $base and '
    'confirms them as the seeded admin.',
  );
  final random = Random.secure();
  final suffix = List.generate(
    8,
    (_) => random.nextInt(36).toRadixString(36),
  ).join();
  final username = 'smoke$suffix';
  final password =
      'Aa1!${base64Url.encode(List<int>.generate(18, (_) => random.nextInt(256)))}';

  final store = _MemoryStore();
  final authApi = AuthApi(dio: createDio(baseUri: base));
  final authorized = createAuthorizedDio(
    baseUri: base,
    store: store,
    refresher: authApi,
    signedOut: SignedOutSignal(),
  );
  final auth = DefaultAuthRepository(
    authApi: authApi,
    profileApi: ProfileApi(dio: authorized),
    store: store,
  );
  final catalog = CatalogApi(dio: createDio(baseUri: base));
  final rentals = RentalApi(dio: authorized);
  final payments = PaymentApi(dio: authorized);

  stdout.writeln('base $base, synthetic user $username');
  await auth.register(
    RegistrationData(
      username: username,
      email: '$username@example.com',
      password: password,
    ),
  );
  _check('register signs the synthetic user in', store.tokens != null);

  final missing = await _errorOf(payments.createPaymentIntent(999999999));
  _check(
    'PAY-01 an unknown rental maps to PaymentNotFoundFailure',
    missing is PaymentNotFoundFailure,
    '$missing',
  );

  final used = <int>{};
  final near = await _requestRental(rentals, catalog, [2, 3, 4], used);
  _check(
    'a near-term request is REQUESTED',
    near.status == RentalStatus.requested,
    'id ${near.id}, total ${near.totalPrice} ${near.currency}',
  );
  final early = await _errorOf(payments.createPaymentIntent(near.id));
  _check(
    'RNT-02 payment-intent on a REQUESTED rental maps to not confirmed',
    early is PaymentNotConfirmedFailure,
    '$early',
  );
  final none = await _errorOf(payments.getPayment(near.id));
  _check(
    'PAY-03 a rental with no payment maps to PaymentNotFoundFailure',
    none is PaymentNotFoundFailure,
    '$none',
  );

  final adminPassword = _adminPassword();
  if (adminPassword == null) {
    stdout.writeln(
      'SKIPPED  admin confirmation: set SMOKE_ADMIN_PASSWORD or run in a '
      'terminal to enter the seed admin password. The Confirmed-rental '
      'checks did not run.',
    );
    await rentals.cancelRental(near.id);
    stdout.writeln(
      _failures == 0 ? 'PARTIAL (customer-only checks passed)' : 'FAILED',
    );
    exit(_failures == 0 ? _partialExit : 1);
  }

  final adminGrant = await AuthApi(dio: createDio(baseUri: base))
      .login(username: _adminUsername, password: adminPassword);
  final adminDio = createDio(baseUri: base)
    ..options.headers['Authorization'] =
        'Bearer ${adminGrant.tokens.accessToken}';
  Future<void> confirm(int id) async {
    await adminDio.post<Object?>(
      '/api/v1/rentals/$id/confirm',
      data: {'notes': 'smoke test'},
    );
  }

  await confirm(near.id);
  final confirmed = await rentals.rental(near.id);
  _check(
    'the seeded admin confirmed the rental',
    confirmed.status == RentalStatus.confirmed,
    '${confirmed.status}',
  );
  _check(
    'the payment window is open for the near-term rental',
    isPaymentWindowOpen(confirmed.paymentOpensOn, _utcToday()),
    'opens ${confirmed.paymentOpensOn}',
  );

  final intent = await payments.createPaymentIntent(near.id);
  final key = intent.publishableKey;
  _check(
    'PAY-05 D-23 the dev stub returns the intent already AUTHORIZED',
    intent.status == RentalPaymentStatus.authorized &&
        intent.isSecured &&
        intent.clientSecret.startsWith('stub_secret_') &&
        (key == null || key.isEmpty),
    'status ${intent.status}, amount ${intent.amount} ${intent.currency}, '
        'publishable key ${key == null || key.isEmpty ? 'absent' : 'present'}',
  );
  _check(
    'D-04 D-23 the app would skip the sheet: secured, and no pk_test_ key',
    intent.isSecured && !isTestPublishableKey(key),
  );
  final again = await payments.createPaymentIntent(near.id);
  _check(
    'PAY-01 the payment intent is idempotent',
    again.paymentId == intent.paymentId,
    'payment ${intent.paymentId}',
  );
  final summary = await payments.getPayment(near.id);
  _check(
    'PAY-03 GET /payment reads AUTHORIZED with the rental total',
    summary.status == RentalPaymentStatus.authorized &&
        (summary.amount - confirmed.totalPrice).abs() < 0.005 &&
        (summary.refundedAmount ?? 0) == 0,
    '${summary.status} ${summary.amount} ${summary.currency}',
  );
  final shown = cancelOutcomeFor(confirmed.status, summary.status);
  _check(
    'D-25 the Confirmed cancel dialog would state the hold is released',
    shown == CancelPaymentOutcome.authorized,
    '$shown',
  );

  final fresh = await rentals.rental(near.id);
  final freshPayment = await payments.getPayment(near.id);
  _check(
    'D-18 the re-read before cancel still allows it and matches the dialog',
    apiAllowsCancel(fresh.status) &&
        cancelOutcomeFor(fresh.status, freshPayment.status) == shown,
  );
  final cancelled = await rentals.cancelRental(near.id);
  final after = await payments.getPayment(near.id);
  _check(
    'D-18 the Confirmed rental is cancelled by the customer',
    cancelled.status == RentalStatus.cancelled &&
        cancelled.cancelledBy == CancelledBy.customer,
    '${cancelled.status} by ${cancelled.cancelledBy}',
  );
  _check(
    'PAY-07 the payment becomes CANCELLED with nothing taken',
    after.status == RentalPaymentStatus.cancelled &&
        (after.refundedAmount ?? 0) == 0,
    '${after.status}, refunded ${after.refundedAmount ?? 0}',
  );

  final closed = await _errorOf(payments.createPaymentIntent(near.id));
  final reread = await rentals.rental(near.id);
  _check(
    'PAY-06 D-24 payment-intent on a cancelled rental is refused and the '
        're-read says cancelled',
    (closed is PaymentNotConfirmedFailure ||
            closed is PaymentConflictFailure) &&
        reread.status == RentalStatus.cancelled,
    '$closed, ${reread.status}',
  );

  final far = await _requestRental(rentals, catalog, [30, 35, 40], used);
  await confirm(far.id);
  final window = await _errorOf(payments.createPaymentIntent(far.id));
  final opens = window is PaymentWindowNotOpenFailure ? window.opensOn : null;
  final farConfirmed = await rentals.rental(far.id);
  _check(
    'PAY-06 an early payment-intent maps to window not open with the date',
    opens != null &&
        opens.isBefore(far.startDate) &&
        farConfirmed.paymentOpensOn == opens &&
        !isPaymentWindowOpen(farConfirmed.paymentOpensOn, _utcToday()),
    'opens ${opens == null ? 'unknown' : opens.toIso8601String().substring(0, 10)}',
  );
  PaymentSummary? farPayment;
  final farError = await _errorOf(
    payments.getPayment(far.id).then((value) {
      farPayment = value;
      return value;
    }),
  );
  _check(
    'D-25 an unpaid Confirmed rental has no secured payment and would say '
    'nothing was taken',
    (farError == null || farError is PaymentNotFoundFailure) &&
        !(farPayment?.status.isSecured ?? false) &&
        cancelOutcomeFor(farConfirmed.status, farPayment?.status) ==
            CancelPaymentOutcome.unpaid,
    farError == null ? 'payment ${farPayment?.status}' : '$farError',
  );
  final farCancelled = await rentals.cancelRental(far.id);
  _check(
    'the unpaid Confirmed rental is cancelled',
    farCancelled.status == RentalStatus.cancelled,
    '${farCancelled.status}',
  );

  stdout.writeln(_failures == 0 ? 'ALL PASS' : '$_failures FAILED');
  exit(_failures == 0 ? 0 : 1);
}
