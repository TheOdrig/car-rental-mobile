import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:car_rental_mobile/src/features/auth/data/auth_api.dart';
import 'package:car_rental_mobile/src/features/auth/data/default_auth_repository.dart';
import 'package:car_rental_mobile/src/features/auth/data/profile_api.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_failure.dart';
import 'package:car_rental_mobile/src/features/auth/domain/registration_data.dart';
import 'package:car_rental_mobile/src/features/catalog/data/catalog_api.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_search_query.dart';
import 'package:car_rental_mobile/src/features/damages/data/damage_api.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_failure.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_rules.dart';
import 'package:car_rental_mobile/src/features/payments/data/payment_api.dart';
import 'package:car_rental_mobile/src/features/profile/data/dio_secure_image_loader.dart';
import 'package:car_rental_mobile/src/features/profile/data/profile_settings_api.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_failure.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_repository.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_rules.dart';
import 'package:car_rental_mobile/src/features/profile/domain/secure_image_loader.dart';
import 'package:car_rental_mobile/src/features/rentals/data/rental_api.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_draft.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_failure.dart';
import 'package:car_rental_mobile/src/network/dio_factory.dart';
import 'package:car_rental_mobile/src/network/session_tokens.dart';
import 'package:dio/dio.dart';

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
  } on ProfileFailure catch (failure) {
    return failure;
  } on DamageFailure catch (failure) {
    return failure;
  } on RentalFailure catch (failure) {
    return failure;
  } on AuthFailure catch (failure) {
    return failure;
  } on RefreshRejectedException catch (failure) {
    return failure;
  } on SecureImageException catch (failure) {
    return failure;
  }
}

final _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? 0xedb88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

int _crc32(List<int> data) {
  var c = 0xffffffff;
  for (final byte in data) {
    c = _crcTable[(c ^ byte) & 0xff] ^ (c >> 8);
  }
  return c ^ 0xffffffff;
}

Uint8List _chunk(String type, List<int> data) {
  final body = [...type.codeUnits, ...data];
  final out = BytesBuilder()
    ..add((ByteData(4)..setUint32(0, data.length)).buffer.asUint8List())
    ..add(body)
    ..add((ByteData(4)..setUint32(0, _crc32(body))).buffer.asUint8List());
  return out.toBytes();
}

Uint8List _png(int seed) {
  const size = 8;
  final raw = BytesBuilder();
  for (var y = 0; y < size; y++) {
    raw.addByte(0);
    for (var x = 0; x < size; x++) {
      raw.add([(x * 30 + seed) & 0xff, (y * 30 + seed) & 0xff, seed & 0xff]);
    }
  }
  final header = ByteData(13)
    ..setUint32(0, size)
    ..setUint32(4, size)
    ..setUint8(8, 8)
    ..setUint8(9, 2);
  return (BytesBuilder()
        ..add(const [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])
        ..add(_chunk('IHDR', header.buffer.asUint8List()))
        ..add(_chunk('IDAT', ZLibEncoder().convert(raw.toBytes())))
        ..add(_chunk('IEND', const [])))
      .toBytes();
}

bool _isPng(Uint8List bytes) =>
    bytes.length > 8 &&
    bytes[0] == 0x89 &&
    bytes[1] == 0x50 &&
    bytes[2] == 0x4e &&
    bytes[3] == 0x47;

bool _same(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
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
  final echo = stdin.echoMode;
  try {
    stdout.write('Seed admin password (input hidden, not stored): ');
    stdin.echoMode = false;
    final line = stdin.readLineSync();
    stdout.writeln();
    return line == null || line.isEmpty ? null : line;
  } on StdinException {
    stdout.writeln();
    return null;
  } finally {
    try {
      stdin.echoMode = echo;
    } on StdinException {
      stdout.write('');
    }
  }
}

String _suffix(Random random) =>
    List.generate(8, (_) => random.nextInt(36).toRadixString(36)).join();

String _password(Random random) =>
    'Aa1!${base64Url.encode(List<int>.generate(18, (_) => random.nextInt(256)))}';

class _Session {
  _Session(this.base) {
    authApi = AuthApi(dio: createDio(baseUri: base));
    authorized = createAuthorizedDio(
      baseUri: base,
      store: store,
      refresher: authApi,
      signedOut: SignedOutSignal(),
    );
    auth = DefaultAuthRepository(
      authApi: authApi,
      profileApi: ProfileApi(dio: authorized),
      store: store,
    );
    profiles = ProfileSettingsApi(dio: authorized);
    damages = DamageApi(dio: authorized);
    rentals = RentalApi(dio: authorized);
    payments = PaymentApi(dio: authorized);
    images = DioSecureImageLoader(
      authorized: authorized,
      plain: createDio(baseUri: base),
      apiBase: base,
    );
  }

  final Uri base;
  final store = _MemoryStore();
  late final AuthApi authApi;
  late final Dio authorized;
  late final DefaultAuthRepository auth;
  late final ProfileSettingsApi profiles;
  late final DamageApi damages;
  late final RentalApi rentals;
  late final PaymentApi payments;
  late final DioSecureImageLoader images;
}

Future<void> _profileHalf(
  _Session me,
  String username,
  String password,
  Random random,
) async {
  final read = await me.profiles.profile();
  _check(
    'PRF-01 GET /users/me/profile returns the synthetic user',
    read.username == username && !read.hasAvatar,
    'id ${read.id}, emailVerified ${read.emailVerified}',
  );

  final updated = await me.profiles.updateProfile(
    const ProfileUpdate(
      firstName: ' Smoke ',
      lastName: 'Tester',
      phone: '+90 555 123-45 67',
    ),
  );
  _check(
    'PRF-01 PUT replaces the profile; phone is sent without separators',
    updated.firstName == 'Smoke' &&
        updated.lastName == 'Tester' &&
        updated.phone == '+905551234567',
    '${updated.firstName} ${updated.lastName} ${updated.phone}',
  );
  final reread = await me.profiles.profile();
  _check(
    'PRF-01 a read after the PUT returns the saved values',
    reread.firstName == 'Smoke' &&
        reread.lastName == 'Tester' &&
        reread.phone == '+905551234567',
  );
  final cleared = await me.profiles.updateProfile(
    const ProfileUpdate(firstName: 'Smoke'),
  );
  _check(
    'PRF-01 omitted fields are cleared by the PUT',
    cleared.firstName == 'Smoke' &&
        cleared.lastName == null &&
        cleared.phone == null,
  );
  final invalid = await me.authorized.put<Object?>(
    '/api/v1/users/me/profile',
    data: {'phone': 'abc'},
    options: Options(validateStatus: (_) => true),
  );
  final invalidBody = invalid.data;
  final invalidFields = invalidBody is Map<String, dynamic>
      ? invalidBody['errors']
      : null;
  _check(
    'PRF-01 a bad phone is a 400 with a field error (never sent by the app)',
    invalid.statusCode == 400 &&
        invalidFields is List<dynamic> &&
        invalidFields.any(
          (e) => e is Map<String, dynamic> && e['field'] == 'phone',
        ),
    'status ${invalid.statusCode}',
  );

  final png = _png(1);
  final url = await me.profiles.uploadAvatar(
    AvatarFile(name: 'avatar.png', mimeType: 'image/png', bytes: png),
  );
  _check(
    'PRF-03 POST /users/me/avatar answers 200 with an avatarUrl',
    url != null && url.startsWith('/api/v1/files/avatars/'),
    '$url',
  );
  final withAvatar = await me.profiles.profile();
  _check(
    'PRF-03 the profile read after the upload carries the avatar',
    withAvatar.avatarUrl == url,
  );
  final fetched = await me.images.load(withAvatar.avatarUrl!);
  _check(
    'PRF-03 D-34 the avatar loads with the bearer and is the uploaded PNG',
    _isPng(fetched) && _same(fetched, png),
    '${fetched.length} bytes',
  );
  final bare = await createDio(baseUri: me.base).get<List<int>>(
    withAvatar.avatarUrl!,
    options: Options(
      responseType: ResponseType.bytes,
      validateStatus: (_) => true,
    ),
  );
  _check(
    'PRF-03 the same URL without a bearer is refused',
    bare.statusCode == 401 || bare.statusCode == 403,
    'status ${bare.statusCode}',
  );
  final text = await _errorOf(
    me.profiles.uploadAvatar(
      AvatarFile(
        name: 'avatar.png',
        mimeType: 'image/png',
        bytes: Uint8List.fromList(utf8.encode('not an image at all')),
      ),
    ),
  );
  _check(
    'PRF-03 the API refuses a file that is not an image with FILE_UPLOAD_ERROR',
    text is AvatarRejectedFailure && (text.message?.isNotEmpty ?? false),
    '$text ${text is AvatarRejectedFailure ? text.message : ''}',
  );
  final stillThere = await me.profiles.profile();
  _check(
    'PRF-03 a refused upload keeps the previous avatar',
    stillThere.avatarUrl == url,
  );

  final second = await me.profiles.uploadAvatar(
    AvatarFile(name: 'second.png', mimeType: 'image/png', bytes: _png(2)),
  );
  _check(
    'PRF-03 a second upload replaces the avatar',
    second != null && second != url,
  );
  final replaced = await _errorOf(me.images.load(url!));
  _check(
    'PRF-03 the replaced avatar file is gone (404)',
    replaced is SecureImageException && replaced.statusCode == 404,
    '$replaced',
  );

  await me.profiles.removeAvatar();
  final removed = await me.profiles.profile();
  _check('PRF-03 DELETE /users/me/avatar removes it', !removed.hasAvatar);
  final gone = await _errorOf(me.images.load(second!));
  _check(
    'PRF-03 the removed avatar file is gone (404)',
    gone is SecureImageException && gone.statusCode == 404,
    '$gone',
  );

  final wrong = await _errorOf(
    me.profiles.changePassword(
      current: 'definitely-wrong-1',
      next: '${password}x',
    ),
  );
  _check(
    'PRF-02 a wrong current password maps to PasswordIncorrectFailure',
    wrong is PasswordIncorrectFailure,
    '$wrong',
  );
  final same = await _errorOf(
    me.profiles.changePassword(current: password, next: password),
  );
  _check(
    'PRF-02 the same password maps to PasswordRejectedFailure with the API text',
    same is PasswordRejectedFailure &&
        (same.message ?? '').contains('must be different'),
    '${same is PasswordRejectedFailure ? same.message : same}',
  );

  final oldRefresh = (await me.store.read())!.refreshToken;
  final fresh = '${_password(random)}n';
  await me.profiles.changePassword(current: password, next: fresh);
  _check('PRF-02 POST /users/me/password answers 200', true);
  final rejected = await _errorOf(me.authApi.refresh(oldRefresh));
  _check(
    'PRF-02 D-29 the old refresh token is rejected after the change',
    rejected is RefreshRejectedException,
    '$rejected',
  );
  final oldLogin = await _errorOf(
    AuthApi(dio: createDio(baseUri: me.base))
        .login(username: username, password: password),
  );
  _check(
    'PRF-02 the old password no longer signs in',
    oldLogin is InvalidCredentialsFailure,
    '$oldLogin',
  );
  final newLogin = await AuthApi(dio: createDio(baseUri: me.base))
      .login(username: username, password: fresh);
  _check('PRF-02 the new password signs in', newLogin.username == username);
}

Future<Rental> _requestRentalToday(
  RentalApi rentals,
  CatalogApi catalog,
) async {
  final cars = await catalog.searchCars(const CarSearchQuery(size: 20));
  final today = _utcToday();
  for (final car in cars.cars) {
    try {
      return await rentals.requestRental(
        RentalDraft(
          carId: car.id,
          startDate: today,
          endDate: _plusDays(today, 2),
        ),
      );
    } on RentalFailure {
      continue;
    }
  }
  stdout.writeln('FAIL  no car accepted a rental starting today');
  exit(1);
}

Future<void> _damagesHalf(
  _Session me,
  String adminPassword,
  Uri base,
  Random random,
) async {
  final empty = await me.damages.myDamages();
  _check('DMG-01 a fresh customer has no damages', empty.isEmpty);
  final missing = await _errorOf(me.damages.damage(999999999));
  _check(
    'DMG-01 an unknown damage maps to DamageNotFoundFailure',
    missing is DamageNotFoundFailure,
    '$missing',
  );

  final adminGrant = await AuthApi(dio: createDio(baseUri: base))
      .login(username: _adminUsername, password: adminPassword);
  final admin = createDio(baseUri: base)
    ..options.headers['Authorization'] =
        'Bearer ${adminGrant.tokens.accessToken}';

  final catalog = CatalogApi(dio: createDio(baseUri: base));
  final rental = await _requestRentalToday(me.rentals, catalog);
  await admin.post<Object?>(
    '/api/v1/rentals/${rental.id}/confirm',
    data: {'notes': 'smoke test'},
  );
  final intent = await me.payments.createPaymentIntent(rental.id);
  _check(
    'setup: the rental is confirmed and its stub payment is AUTHORIZED',
    intent.isSecured,
    'rental ${rental.id}, ${intent.status}',
  );
  await admin.post<Object?>(
    '/api/v1/rentals/${rental.id}/pickup',
    data: {'notes': 'smoke test'},
  );

  final created = await admin.post<Map<String, dynamic>>(
    '/api/v1/admin/damages',
    queryParameters: {'rentalId': rental.id},
    data: {
      'description': 'Smoke test scratch on the front bumper.',
      'category': 'SCRATCH',
      'initialSeverity': 'MODERATE',
      'damageLocation': 'Front bumper',
    },
  );
  final damageId = (created.data!['id'] as num).toInt();
  _check(
    'setup: the admin created a damage report',
    damageId > 0,
    'id $damageId',
  );

  final reported = await me.damages.damage(damageId);
  _check(
    'DMG-01 the customer reads a REPORTED damage with its car and location',
    reported.status == DamageStatus.reported &&
        reported.rentalId == rental.id &&
        reported.damageLocation == 'Front bumper' &&
        reported.photos.isEmpty,
    '${reported.status}',
  );
  final listed = await me.damages.myDamages();
  _check(
    'DMG-01 D-32 GET /damages/me lists it',
    listed.any((d) => d.id == damageId),
    '${listed.length} item(s)',
  );
  _check(
    'DMG-02 only CHARGED can be disputed: REPORTED is not offered',
    !canDisputeDamage(reported.status),
  );
  final early = await _errorOf(
    me.damages.dispute(damageId, reason: 'Too early'),
  );
  _check(
    'DMG-02 D-33 a dispute on a REPORTED damage is a 400 DAMAGE_DISPUTE_ERROR '
    'with the API message',
    early is DamageDisputeRejectedFailure &&
        (early.message ?? '').contains('REPORTED'),
    early is DamageDisputeRejectedFailure ? '${early.message}' : '$early',
  );

  final photo = _png(7);
  await admin.post<Object?>(
    '/api/v1/admin/damages/$damageId/photos',
    data: FormData.fromMap({
      'photos': [
        MultipartFile.fromBytes(
          photo,
          filename: 'front.png',
          contentType: DioMediaType.parse('image/png'),
        ),
        MultipartFile.fromBytes(
          _png(8),
          filename: 'wide.png',
          contentType: DioMediaType.parse('image/png'),
        ),
      ],
    }),
  );
  await admin.post<Object?>(
    '/api/v1/admin/damages/$damageId/assess',
    data: {
      'category': 'SCRATCH',
      'severity': 'MODERATE',
      'repairCostEstimate': 120,
      'currency': 'USD',
      'insuranceCoverage': false,
      'assessmentNotes': 'smoke test',
    },
  );
  final assessed = await me.damages.damage(damageId);
  _check(
    'DMG-01 an ASSESSED damage shows the cost details',
    assessed.status == DamageStatus.assessed &&
        assessed.repairCostEstimate == 120 &&
        (assessed.customerLiability ?? 0) > 0,
    '${assessed.status}, liability ${assessed.customerLiability}',
  );
  final notYet = await _errorOf(
    me.damages.dispute(damageId, reason: 'Not charged yet'),
  );
  _check(
    'DMG-02 an ASSESSED damage cannot be disputed either',
    notYet is DamageDisputeRejectedFailure,
    '$notYet',
  );

  final charge = await admin.post<Map<String, dynamic>>(
    '/api/v1/admin/damages/$damageId/charge',
  );
  final charged = charge.data!['charged'] == true;
  _check(
    'setup: the admin charged the damage (stub gateway)',
    charged,
    'status ${charge.data!['status']}, ${charge.data!['message']}',
  );
  final chargedDamage = await me.damages.damage(damageId);
  _check(
    'DMG-02 the damage is now CHARGED and can be disputed',
    chargedDamage.status == DamageStatus.charged &&
        canDisputeDamage(chargedDamage.status),
    '${chargedDamage.status}',
  );

  _check(
    'DMG-03 the damage carries both photos in upload order',
    chargedDamage.photos.length == 2 &&
        chargedDamage.photos.first.fileName == 'front.png',
    '${chargedDamage.photos.length} photo(s)',
  );
  final first = chargedDamage.photos.first;
  _check(
    'DMG-03 D-34 the photo URL is a relative /api/v1/files/damage-photos/ path',
    first.url.startsWith('/api/v1/files/damage-photos/'),
    first.url,
  );
  final viaEndpoint = await me.authorized.get<String>(
    '/api/v1/damages/photos/${first.id}/url',
    options: Options(responseType: ResponseType.plain),
  );
  final endpointUrl = (viaEndpoint.data ?? '').trim().replaceAll('"', '');
  _check(
    'DMG-03 GET /damages/photos/{id}/url returns the same URL as the report',
    endpointUrl == first.url,
    endpointUrl,
  );
  final loaded = await me.images.load(first.url);
  _check(
    'DMG-03 D-34 the photo loads with the bearer and is the uploaded PNG',
    _isPng(loaded) && _same(loaded, photo),
    '${loaded.length} bytes',
  );

  final other = _Session(base);
  final otherName = 'smoke${_suffix(random)}';
  await other.auth.register(
    RegistrationData(
      username: otherName,
      email: '$otherName@example.com',
      password: _password(random),
    ),
  );
  final foreignDetail = await _errorOf(other.damages.damage(damageId));
  final foreignDispute = await _errorOf(
    other.damages.dispute(damageId, reason: 'Not mine'),
  );
  final foreignPhoto = await _errorOf(other.images.load(first.url));
  final foreignUrl = await other.authorized.get<Object?>(
    '/api/v1/damages/photos/${first.id}/url',
    options: Options(validateStatus: (_) => true),
  );
  _check(
    'privacy: another customer gets 404 for the damage, the dispute, the '
        'photo file and the photo URL',
    foreignDetail is DamageNotFoundFailure &&
        foreignDispute is DamageNotFoundFailure &&
        foreignPhoto is SecureImageException &&
        foreignPhoto.statusCode == 404 &&
        foreignUrl.statusCode == 404,
    '$foreignDetail, $foreignDispute, $foreignPhoto, ${foreignUrl.statusCode}',
  );

  await me.damages.dispute(
    damageId,
    reason: '  The scratch was already there at pickup.  ',
    comments: 'See the pickup photos.',
  );
  _check('DMG-02 POST /damages/{id}/dispute answers 201', true);
  final disputed = await me.damages.damage(damageId);
  _check(
    'DMG-02 the re-read shows DISPUTED with the reason, comments and date',
    disputed.status == DamageStatus.disputed &&
        disputed.disputeReason == 'The scratch was already there at pickup.' &&
        disputed.disputeComments == 'See the pickup photos.' &&
        disputed.disputedAt != null &&
        hasDisputeActivity(disputed) &&
        !canDisputeDamage(disputed.status),
    '${disputed.status}, original ${disputed.originalLiability}',
  );
  final again = await _errorOf(
    me.damages.dispute(damageId, reason: 'Second try'),
  );
  _check(
    'DMG-02 D-33 a second dispute is refused with the DISPUTED message',
    again is DamageDisputeRejectedFailure &&
        (again.message ?? '').contains('DISPUTED'),
    again is DamageDisputeRejectedFailure ? '${again.message}' : '$again',
  );

  await admin.post<Object?>(
    '/api/v1/admin/damages/$damageId/resolve',
    data: {
      'adjustedCustomerLiability': 60,
      'adjustedRepairCost': 120,
      'resolutionNotes': 'Partly accepted (smoke).',
    },
  );
  final resolved = await me.damages.damage(damageId);
  _check(
    'DMG-01 a RESOLVED damage carries the final liability, refund and notes',
    resolved.status == DamageStatus.resolved &&
        resolved.resolutionNotes == 'Partly accepted (smoke).' &&
        resolved.resolvedAt != null &&
        resolved.customerLiability == 60 &&
        (resolved.refundAmount ?? 0) > 0,
    '${resolved.status}, liability ${resolved.customerLiability}, '
        'refund ${resolved.refundAmount}',
  );

  await admin.post<Object?>(
    '/api/v1/rentals/${rental.id}/return',
    data: {'notes': 'smoke test'},
  );
  final back = await me.rentals.rental(rental.id);
  _check(
    'cleanup: the rental is returned so the car is free again',
    back.status == RentalStatus.returned,
    '${back.status}',
  );
}

Future<void> main(List<String> args) async {
  final base = Uri.parse(args.isEmpty ? 'http://127.0.0.1:8082' : args.first);
  const loopback = {'127.0.0.1', 'localhost', '::1'};
  if (!loopback.contains(base.host)) {
    stderr.writeln('Refusing a non-loopback host: $base');
    exit(2);
  }
  stdout.writeln(
    'This script creates synthetic accounts, a rental and a damage report on '
    '$base and drives them as the seeded admin.',
  );
  final random = Random.secure();
  final username = 'smoke${_suffix(random)}';
  final password = _password(random);

  final me = _Session(base);
  stdout.writeln('base $base, synthetic user $username');
  await me.auth.register(
    RegistrationData(
      username: username,
      email: '$username@example.com',
      password: password,
    ),
  );
  _check('register signs the synthetic user in', me.store.tokens != null);

  final adminPassword = _adminPassword();
  if (adminPassword == null) {
    stdout.writeln(
      'SKIPPED  the damage checks need the seeded admin: set '
      'SMOKE_ADMIN_PASSWORD or run in a terminal.',
    );
  } else {
    await _damagesHalf(me, adminPassword, base, random);
  }
  await _profileHalf(me, username, password, random);

  if (adminPassword == null) {
    stdout.writeln(
      _failures == 0 ? 'PARTIAL (profile checks only passed)' : 'FAILED',
    );
    exit(_failures == 0 ? _partialExit : 1);
  }
  stdout.writeln(_failures == 0 ? 'ALL PASS' : '$_failures FAILED');
  exit(_failures == 0 ? 0 : 1);
}
