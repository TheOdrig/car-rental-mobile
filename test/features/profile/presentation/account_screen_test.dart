import 'package:car_rental_mobile/src/dev_gallery/cases/account/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/profile_fixture_data.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/account_screen.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_copy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/phone_harness.dart';

final _expected = <String, List<String>>{
  'default': [
    ProfileCopy.accountTitle,
    'Jordan Rivers',
    'jordan.rivers@example.com',
    '@jrivers',
    ProfileCopy.personalInfo,
    ProfileCopy.security,
    ProfileCopy.myDamages,
    ProfileCopy.logOut,
  ],
  'no-photo': ['JR', 'Jordan Rivers'],
  'username-only': ['SA', 'sam.test', ProfileCopy.noEmail, '@sam.test'],
};

AccountScreen _screen({
  VoidCallback? onOpenProfile,
  VoidCallback? onOpenSecurity,
  VoidCallback? onOpenDamages,
  VoidCallback? onLogout,
}) {
  return AccountScreen(
    profile: fixtureProfile,
    imageBuilder: fixtureImageBuilder,
    onOpenProfile: onOpenProfile ?? () {},
    onOpenSecurity: onOpenSecurity ?? () {},
    onOpenDamages: onOpenDamages ?? () {},
    onLogout: onLogout ?? () {},
  );
}

void main() {
  defineStateRenderTests(accountScreen, _expected);

  group('F-08 F-09 entries', () {
    testWidgets('each entry and Log out call their callback', (tester) async {
      final calls = <String>[];
      await pumpPhoneWidget(
        tester,
        Scaffold(
          body: _screen(
            onOpenProfile: () => calls.add('profile'),
            onOpenSecurity: () => calls.add('security'),
            onOpenDamages: () => calls.add('damages'),
            onLogout: () => calls.add('logout'),
          ),
        ),
      );
      await tester.tap(find.text(ProfileCopy.personalInfo));
      await tester.tap(find.text(ProfileCopy.security));
      await tester.tap(find.text(ProfileCopy.myDamages));
      await tester.tap(find.text(ProfileCopy.logOut));
      expect(calls, ['profile', 'security', 'damages', 'logout']);
    });

    testWidgets('no Payment Methods entry is offered (O-17)', (tester) async {
      await pumpPhoneWidget(tester, Scaffold(body: _screen()));
      expect(find.textContaining('Payment'), findsNothing);
    });
  });

  group('stress', () {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('very long identity at scale $scale', (tester) async {
        await pumpPhoneWidget(
          tester,
          Scaffold(
            body: AccountScreen(
              profile: ProfileDetails(
                id: 1,
                username: 'x' * 60,
                firstName: 'Bartholomew-Alexander-Maximilian',
                lastName: 'Featherstonehaugh-Cholmondeley-Marjoribanks',
                email: '${'long' * 20}@example-company-with-long-name.example',
                avatarUrl: profileAvatarUrl,
              ),
              imageBuilder: fixtureImageBuilder,
              onOpenProfile: () {},
              onOpenSecurity: () {},
              onOpenDamages: () {},
              onLogout: () {},
            ),
          ),
          textScale: scale,
          height: 1400,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
