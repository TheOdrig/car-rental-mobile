import 'package:car_rental_mobile/src/features/auth/data/token_vault.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../support/fake_http.dart';

class _MockStorage extends Mock implements FlutterSecureStorage {}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  group('TokenVault', () {
    test('AUT-02 round-trips access, refresh and expiry', () async {
      final vault = TokenVault();

      await vault.write(tokensOf('a1', 'r1'));
      final tokens = await vault.read();

      expect(tokens?.accessToken, 'a1');
      expect(tokens?.refreshToken, 'r1');
      expect(tokens?.expiresAt, testNow.add(const Duration(minutes: 15)));
    });

    test('AUT-02 keeps tokens only in secure storage', () async {
      final vault = TokenVault();
      await vault.write(tokensOf('a1', 'r1'));

      final all = await const FlutterSecureStorage().readAll();

      expect(all.keys, [TokenVault.storageKey]);
    });

    test('returns null when nothing is stored', () async {
      expect(await TokenVault().read(), isNull);
    });

    test('clear removes the stored tokens', () async {
      final vault = TokenVault();
      await vault.write(tokensOf('a1', 'r1'));

      await vault.clear();

      expect(await vault.read(), isNull);
    });

    test('a corrupt entry is dropped and read as signed out', () async {
      FlutterSecureStorage.setMockInitialValues({
        TokenVault.storageKey: '{not json',
      });
      final vault = TokenVault();

      expect(await vault.read(), isNull);
      expect(await const FlutterSecureStorage().readAll(), isEmpty);
    });

    test('an entry with missing fields is dropped', () async {
      FlutterSecureStorage.setMockInitialValues({
        TokenVault.storageKey: '{"access":"a"}',
      });

      expect(await TokenVault().read(), isNull);
    });
    test(
      'a platform error on read deletes the entry and reads as signed out',
      () async {
        final storage = _MockStorage();
        when(() => storage.read(key: any(named: 'key')))
            .thenThrow(PlatformException(code: 'keystore'));
        when(() => storage.delete(key: any(named: 'key')))
            .thenAnswer((_) async {});

        expect(await TokenVault(storage: storage).read(), isNull);
        verify(() => storage.delete(key: TokenVault.storageKey)).called(1);
      },
    );

    test('M1 write and clear bump the epoch', () async {
      final vault = TokenVault();
      final start = vault.epoch;

      await vault.write(tokensOf('a1', 'r1'));
      expect(vault.epoch, start + 1);
      await vault.clear();
      expect(vault.epoch, start + 2);
    });

    test('M1 rotate writes only while the epoch is unchanged', () async {
      final vault = TokenVault();
      await vault.write(tokensOf('a1', 'r1'));
      final epoch = vault.epoch;

      expect(
        await vault.rotate(tokensOf('a2', 'r2'), expectedEpoch: epoch),
        isTrue,
      );
      expect((await vault.read())?.refreshToken, 'r2');

      await vault.clear();
      expect(
        await vault.rotate(tokensOf('a3', 'r3'), expectedEpoch: epoch),
        isFalse,
      );
      expect(await vault.read(), isNull);
    });

    test('M1 a clear started during a rotate wins', () async {
      final vault = TokenVault();
      await vault.write(tokensOf('a1', 'r1'));
      final epoch = vault.epoch;

      final rotate = vault.rotate(tokensOf('a2', 'r2'), expectedEpoch: epoch);
      final clear = vault.clear();
      await Future.wait([rotate, clear]);

      expect(await vault.read(), isNull);
    });
  });
}
