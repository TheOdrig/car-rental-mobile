import 'dart:async';

import 'package:car_rental_mobile/src/features/auth/data/auth_api.dart';
import 'package:car_rental_mobile/src/features/auth/data/default_auth_repository.dart';
import 'package:car_rental_mobile/src/features/auth/data/profile_api.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_failure.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_grant.dart';
import 'package:car_rental_mobile/src/features/auth/domain/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../support/fake_http.dart';

class _MockAuthApi extends Mock implements AuthApi {}

class _MockProfileApi extends Mock implements ProfileApi {}

void main() {
  late _MockAuthApi authApi;
  late _MockProfileApi profileApi;
  late MemoryTokenStore store;
  late DefaultAuthRepository repository;

  setUp(() {
    authApi = _MockAuthApi();
    profileApi = _MockProfileApi();
    store = MemoryTokenStore();
    repository = DefaultAuthRepository(
      authApi: authApi,
      profileApi: profileApi,
      store: store,
    );
  });

  group('DefaultAuthRepository', () {
    test('AUT-04 logout calls the API and clears local tokens', () async {
      store.tokens = tokensOf('a1', 'r1');
      when(() => authApi.logout('r1')).thenAnswer((_) async {});

      await repository.logout();

      verify(() => authApi.logout('r1')).called(1);
      expect(store.tokens, isNull);
    });

    test(
      'AUT-04 logout clears local tokens even when the call fails',
      () async {
        store.tokens = tokensOf('a1', 'r1');
        when(() => authApi.logout(any())).thenThrow(const NetworkFailure());

        await repository.logout();

        expect(store.tokens, isNull);
      },
    );

    test('AUT-04 logout without tokens skips the API call', () async {
      await repository.logout();

      verifyNever(() => authApi.logout(any()));
    });

    test('AUT-01 login persists the tokens and returns the profile', () async {
      when(() => authApi.login(username: 'jane', password: 'secret-pass'))
          .thenAnswer(
            (_) async =>
                AuthGrant(tokens: tokensOf('a1', 'r1'), username: 'jane'),
          );
      when(() => profileApi.fetch())
          .thenAnswer((_) async => const UserProfile(username: 'jane', id: 3));

      final profile = await repository.login(
        username: 'jane',
        password: 'secret-pass',
      );

      expect(profile.id, 3);
      expect(store.tokens?.refreshToken, 'r1');
    });

    test(
      'AUT-06 login falls back to the username when the profile fails',
      () async {
        when(
          () => authApi.login(
            username: any(named: 'username'),
            password: any(named: 'password'),
          ),
        ).thenAnswer(
          (_) async =>
              AuthGrant(tokens: tokensOf('a1', 'r1'), username: 'jane'),
        );
        when(() => profileApi.fetch()).thenThrow(const NetworkFailure());

        final profile = await repository.login(
          username: 'jane',
          password: 'secret-pass',
        );

        expect(profile.username, 'jane');
        expect(store.tokens, isNotNull);
      },
    );

    test('AUT-06 restore returns null without stored tokens', () async {
      expect(await repository.restore(), isNull);
      verifyNever(() => profileApi.fetch());
    });

    test('AUT-06 restore reads the profile with stored tokens', () async {
      store.tokens = tokensOf('a1', 'r1');
      when(() => profileApi.fetch())
          .thenAnswer((_) async => const UserProfile(username: 'jane'));

      expect((await repository.restore())?.username, 'jane');
    });

    test('AUT-06 restore returns null on a 401 and leaves clearing to the transport', () async {
      store.tokens = tokensOf('a1', 'r1');
      when(() => profileApi.fetch())
          .thenThrow(const InvalidCredentialsFailure());

      expect(await repository.restore(), isNull);
      expect(store.log, isNot(contains('clear')));
    });

    test('m3 logout clears locally before the API call resolves', () async {
      store.tokens = tokensOf('a1', 'r1');
      final gate = Completer<void>();
      when(() => authApi.logout('r1')).thenAnswer((_) => gate.future);

      await repository.logout();

      expect(store.tokens, isNull);
      verify(() => authApi.logout('r1')).called(1);
      gate.complete();
    });

    test('m2 login revokes a stale stored session without failing', () async {
      store.tokens = tokensOf('old-a', 'old-r');
      when(() => authApi.logout('old-r')).thenThrow(const NetworkFailure());
      when(() => authApi.login(username: 'jane', password: 'secret-pass'))
          .thenAnswer(
            (_) async =>
                AuthGrant(tokens: tokensOf('a1', 'r1'), username: 'jane'),
          );
      when(() => profileApi.fetch())
          .thenAnswer((_) async => const UserProfile(username: 'jane'));

      final profile = await repository.login(
        username: 'jane',
        password: 'secret-pass',
      );

      verify(() => authApi.logout('old-r')).called(1);
      expect(profile.username, 'jane');
      expect(store.tokens?.refreshToken, 'r1');
    });

    test('AUT-06 restore keeps tokens on a network failure', () async {
      store.tokens = tokensOf('a1', 'r1');
      when(() => profileApi.fetch()).thenThrow(const NetworkFailure());

      await expectLater(repository.restore(), throwsA(isA<NetworkFailure>()));
      expect(store.tokens, isNotNull);
    });
  });
}
