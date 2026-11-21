import 'package:car_rental_mobile/src/features/auth/data/token_vault.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_http.dart';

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
  });
}
