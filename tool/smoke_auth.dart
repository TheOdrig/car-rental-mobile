import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:car_rental_mobile/src/features/auth/data/auth_api.dart';
import 'package:car_rental_mobile/src/features/auth/data/default_auth_repository.dart';
import 'package:car_rental_mobile/src/features/auth/data/profile_api.dart';
import 'package:car_rental_mobile/src/features/auth/domain/registration_data.dart';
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

Future<bool> _rejected(AuthApi api, String refreshToken) async {
  try {
    await api.refresh(refreshToken);
    return false;
  } on RefreshRejectedException {
    return true;
  }
}

String _randomSecret(Random random) {
  final bytes = List<int>.generate(18, (_) => random.nextInt(256));
  return 'Aa1!${base64Url.encode(bytes)}';
}

Future<void> main(List<String> args) async {
  final base = Uri.parse(args.isEmpty ? 'http://127.0.0.1:8082' : args.first);
  const loopback = {'127.0.0.1', 'localhost', '::1'};
  if (base.scheme == 'http' && !loopback.contains(base.host)) {
    stderr.writeln('Refusing a non-loopback http base URL: $base');
    exit(2);
  }
  stdout.writeln('This script creates synthetic accounts on $base.');
  final random = Random.secure();
  final suffix = List.generate(
    8,
    (_) => random.nextInt(36).toRadixString(36),
  ).join();
  final username = 'smoke$suffix';
  final email = '$username@example.com';
  final password = _randomSecret(random);

  final store = _MemoryStore();
  final authApi = AuthApi(dio: createDio(baseUri: base));
  final authorized = createAuthorizedDio(
    baseUri: base,
    store: store,
    refresher: authApi,
    signedOut: SignedOutSignal(),
  );
  final repository = DefaultAuthRepository(
    authApi: authApi,
    profileApi: ProfileApi(dio: authorized),
    store: store,
  );
  final profileApi = ProfileApi(dio: authorized);

  stdout.writeln('base $base, synthetic user $username');

  final registered = await repository.register(
    RegistrationData(username: username, email: email, password: password),
  );
  _check(
    'register returns tokens and profile',
    registered.username == username && store.tokens != null,
  );

  var profile = await profileApi.fetch();
  _check(
    'profile via bearer',
    profile.username == username && profile.email == email,
    'id ${profile.id}',
  );

  final firstRefresh = store.tokens!.refreshToken;
  store.tokens = SessionTokens(
    accessToken: store.tokens!.accessToken,
    refreshToken: firstRefresh,
    expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
  );
  profile = await profileApi.fetch();
  final rotated = store.tokens!;
  _check(
    'forced refresh rotates the refresh token and the request succeeds',
    profile.username == username &&
        rotated.refreshToken != firstRefresh &&
        rotated.expiresAt.isAfter(DateTime.now()),
  );

  await repository.logout();
  _check('logout clears local tokens', store.tokens == null);
  await Future<void>.delayed(const Duration(seconds: 1));
  _check(
    'refresh token is rejected after logout',
    await _rejected(authApi, rotated.refreshToken),
  );

  final relogin = await repository.login(
    username: username,
    password: password,
  );
  _check('login with username', relogin.username == username);
  final loginRefresh = store.tokens!.refreshToken;
  await authApi.refresh(loginRefresh).then((t) => store.tokens = t);
  _check(
    'rotated-out refresh token is rejected (reuse)',
    await _rejected(authApi, loginRefresh),
  );

  store.tokens = null;
  final byEmail = await repository.login(username: email, password: password);
  _check('login with email', byEmail.username == username);
  await repository.logout();

  stdout.writeln(_failures == 0 ? 'SMOKE OK' : 'SMOKE FAILED ($_failures)');
  exit(_failures == 0 ? 0 : 1);
}
