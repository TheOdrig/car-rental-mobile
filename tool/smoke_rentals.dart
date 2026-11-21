import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:car_rental_mobile/src/features/auth/data/auth_api.dart';
import 'package:car_rental_mobile/src/features/auth/data/default_auth_repository.dart';
import 'package:car_rental_mobile/src/features/auth/data/profile_api.dart';
import 'package:car_rental_mobile/src/features/auth/domain/registration_data.dart';
import 'package:car_rental_mobile/src/features/catalog/data/catalog_api.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_search_query.dart';
import 'package:car_rental_mobile/src/features/rentals/data/rental_api.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_draft.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_failure.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:car_rental_mobile/src/network/dio_factory.dart';
import 'package:car_rental_mobile/src/network/session_tokens.dart';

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

Future<RentalFailure?> _failureOf(Future<Object?> call) async {
  try {
    await call;
    return null;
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

Future<void> main(List<String> args) async {
  final base = Uri.parse(args.isEmpty ? 'http://127.0.0.1:8082' : args.first);
  const loopback = {'127.0.0.1', 'localhost', '::1'};
  if (!loopback.contains(base.host)) {
    stderr.writeln('Refusing a non-loopback host: $base');
    exit(2);
  }
  stdout.writeln(
    'This script creates a synthetic account and rental on $base.',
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

  stdout.writeln('base $base, synthetic user $username');
  await auth.register(
    RegistrationData(
      username: username,
      email: '$username@example.com',
      password: password,
    ),
  );
  _check('register signs the synthetic user in', store.tokens != null);

  final empty = await rentals.myRentals();
  _check('a new account has no rentals', empty.isEmpty);

  final cars = await catalog.searchCars(const CarSearchQuery(size: 5));
  _check('the catalog has available cars', cars.cars.isNotEmpty);
  final today = _utcToday();

  Rental? created;
  RentalDraft? draft;
  for (final car in cars.cars) {
    for (final offset in [20, 45, 70]) {
      final candidate = RentalDraft(
        carId: car.id,
        startDate: _plusDays(today, offset),
        endDate: _plusDays(today, offset + 3),
        notes: 'smoke test note',
      );
      try {
        created = await rentals.requestRental(candidate);
        draft = candidate;
      } on RentalDatesUnavailableFailure {
        continue;
      }
      break;
    }
    if (created != null) break;
  }
  if (created == null || draft == null) {
    stdout.writeln('FAIL  no car accepted a request');
    exit(1);
  }
  final rental = created;
  _check(
    'request returns a REQUESTED rental',
    rental.status == RentalStatus.requested &&
        rental.car?.id == draft.carId &&
        rental.notes == 'smoke test note',
    'id ${rental.id}, ${rental.days} days, total ${rental.totalPrice} '
        '${rental.currency}',
  );

  final preview = await catalog.pricePreview(
    carId: draft.carId,
    start: draft.startDate,
    end: draft.endDate,
  );
  stdout.writeln(
    'dailyPrice finding: rental.dailyPrice ${rental.dailyPrice}, '
    'preview basePrice ${preview.basePrice}, '
    'preview effectiveDailyPrice ${preview.effectiveDailyPrice}, '
    'rental.originalPrice ${rental.originalPrice}, '
    'rental.totalPrice ${rental.totalPrice}, '
    'preview finalPrice ${preview.finalPrice}',
  );
  _check(
    'rental.dailyPrice is the effective daily price, not the base price',
    (rental.dailyPrice - preview.effectiveDailyPrice).abs() < 0.005,
  );
  _check(
    'D-22 the shown daily rate is the base rate and multiplies to the subtotal',
    (baseDailyRate(rental) - preview.basePrice).abs() < 0.005 &&
        !dailyRateIsRounded(rental),
    'base ${baseDailyRate(rental)}, rounded note: ${dailyRateIsRounded(rental)}',
  );

  final mine = await rentals.myRentals();
  final listed = mine.where((r) => r.id == rental.id);
  _check(
    'my rentals lists the new rental',
    mine.length == 1 && listed.isNotEmpty,
    '${mine.length} rentals',
  );
  final match = findCreatedRental(mine, draft, DateTime.now());
  _check('reconcile matches the created rental', match?.id == rental.id);

  final detail = await rentals.rental(rental.id);
  _check(
    'detail returns the same rental',
    detail.id == rental.id &&
        detail.status == RentalStatus.requested &&
        detail.car?.name == rental.car?.name,
    detail.car?.name ?? '',
  );

  final past = await _failureOf(
    rentals.requestRental(
      RentalDraft(
        carId: draft.carId,
        startDate: _plusDays(today, -1),
        endDate: _plusDays(today, 2),
      ),
    ),
  );
  _check(
    'a past start maps to RentalStartInPastFailure',
    past is RentalStartInPastFailure,
    '$past',
  );
  final flat = await _failureOf(
    rentals.requestRental(
      RentalDraft(
        carId: draft.carId,
        startDate: _plusDays(today, 90),
        endDate: _plusDays(today, 90),
      ),
    ),
  );
  _check(
    'end not after start maps to RentalEndBeforeStartFailure',
    flat is RentalEndBeforeStartFailure,
    '$flat',
  );
  final long = await _failureOf(
    rentals.requestRental(
      RentalDraft(
        carId: draft.carId,
        startDate: _plusDays(today, 90),
        endDate: _plusDays(today, 120),
      ),
    ),
  );
  _check(
    '31 days maps to RentalTooLongFailure',
    long is RentalTooLongFailure,
    '$long',
  );
  final far = await _failureOf(
    rentals.requestRental(
      RentalDraft(
        carId: draft.carId,
        startDate: _plusDays(today, 200),
        endDate: _plusDays(today, 203),
      ),
    ),
  );
  _check(
    '200 days ahead maps to RentalTooFarAheadFailure',
    far is RentalTooFarAheadFailure,
    '$far',
  );
  final taken = await _failureOf(rentals.requestRental(draft));
  _check(
    'the same dates map to RentalDatesUnavailableFailure',
    taken is RentalDatesUnavailableFailure,
    '$taken',
  );
  final missing = await _failureOf(rentals.rental(999999999));
  _check(
    'an unknown rental maps to RentalNotFoundFailure',
    missing is RentalNotFoundFailure,
    '$missing',
  );

  final cancelled = await rentals.cancelRental(rental.id);
  _check(
    'cancel returns a CANCELLED rental cancelled by the customer',
    cancelled.status == RentalStatus.cancelled &&
        cancelled.cancelledBy == CancelledBy.customer,
    '${cancelled.status} by ${cancelled.cancelledBy}',
  );
  final after = await rentals.rental(rental.id);
  _check('detail now reads CANCELLED', after.status == RentalStatus.cancelled);
  final again = await _failureOf(rentals.cancelRental(rental.id));
  _check(
    'a second cancel maps to RentalCancelNotAllowedFailure',
    again is RentalCancelNotAllowedFailure,
    '$again',
  );

  final remaining = await rentals.myRentals();
  _check(
    'my rentals shows it under Cancelled',
    rentalsForTab(remaining, RentalTab.cancelled, today).length == 1,
  );

  stdout.writeln(_failures == 0 ? 'ALL PASS' : '$_failures FAILED');
  exit(_failures == 0 ? 0 : 1);
}
