import 'package:car_rental_mobile/src/dev_gallery/cases/change-password/fixtures.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/auth_copy.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/change_password_screen.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_copy.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_validation.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_view_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/phone_harness.dart';

final _expected = <String, List<String>>{
  'default': [
    ProfileCopy.security,
    ProfileCopy.passwordTitle,
    ProfileCopy.passwordDescription,
    ProfileCopy.currentPasswordLabel,
    ProfileCopy.newPasswordLabel,
    ProfileCopy.confirmPasswordLabel,
    ProfileCopy.passwordHint,
    ProfileCopy.updatePassword,
  ],
  'filled': [ProfileCopy.updatePassword],
  'validation': [
    ProfileCopy.currentPasswordRequired,
    ProfileCopy.newPasswordTooShort,
    ProfileCopy.passwordsMismatch,
  ],
  'submitting': [ProfileCopy.updatePassword],
  'wrong-current': [
    ProfileCopy.incorrectCurrentTitle,
    ProfileCopy.incorrectCurrentMessage,
  ],
  'same-password': [
    ProfileCopy.passwordChangeError,
    'New password must be different from current password',
  ],
  'failed': [ProfileCopy.passwordChangeError, 'An unexpected error occurred'],
  'success': [ProfileCopy.passwordChangeSuccess],
};

ChangePasswordScreen _screen(
  ChangePasswordViewState state, {
  ValueChanged<PasswordFormData>? onSubmit,
}) {
  return ChangePasswordScreen(
    state: state,
    onBack: () {},
    onSubmit: onSubmit ?? (_) {},
  );
}

FilledButton _button(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byType(FilledButton));

void main() {
  defineStateRenderTests(changePasswordScreen, _expected);

  group('PRF-02 form', () {
    testWidgets('the button is disabled until a field has text', (
      tester,
    ) async {
      await pumpPhoneWidget(
        tester,
        _screen(const ChangePasswordViewState()),
        height: 1200,
      );
      expect(_button(tester).onPressed, isNull);
      await tester.enterText(find.byType(TextField).first, 'x');
      await tester.pump();
      expect(_button(tester).onPressed, isNotNull);
    });

    testWidgets('submit hands over the three typed values', (tester) async {
      PasswordFormData? sent;
      await pumpPhoneWidget(
        tester,
        _screen(const ChangePasswordViewState(), onSubmit: (f) => sent = f),
        height: 1200,
      );
      await tester.enterText(find.byType(TextField).at(0), 'old-passphrase');
      await tester.enterText(find.byType(TextField).at(1), 'new-passphrase');
      await tester.enterText(find.byType(TextField).at(2), 'new-passphrase');
      await tester.pump();
      await tester.tap(find.text(ProfileCopy.updatePassword));
      expect(sent?.current, 'old-passphrase');
      expect(sent?.next, 'new-passphrase');
      expect(sent?.confirm, 'new-passphrase');
    });

    testWidgets('fields are hidden by default and each can be shown', (
      tester,
    ) async {
      await pumpPhoneWidget(
        tester,
        _screen(const ChangePasswordViewState()),
        height: 1200,
      );
      for (final field in tester.widgetList<TextField>(
        find.byType(TextField),
      )) {
        expect(field.obscureText, isTrue);
      }
      expect(find.byTooltip(AuthCopy.showPassword), findsNWidgets(3));
      await tester.tap(find.byTooltip(AuthCopy.showPassword).at(1));
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField).at(1)).obscureText,
        isFalse,
      );
      expect(
        tester.widget<TextField>(find.byType(TextField).at(0)).obscureText,
        isTrue,
      );
    });

    testWidgets('fields and button are locked while submitting', (
      tester,
    ) async {
      await pumpPhoneWidget(
        tester,
        _screen(const ChangePasswordViewState(submitting: true)),
        height: 1200,
      );
      expect(_button(tester).onPressed, isNull);
      for (final field in tester.widgetList<TextField>(
        find.byType(TextField),
      )) {
        expect(field.enabled, isFalse);
      }
    });

    testWidgets('the screen never offers a two-factor switch', (tester) async {
      await pumpPhoneWidget(
        tester,
        _screen(const ChangePasswordViewState()),
        height: 1200,
      );
      expect(find.textContaining('two-factor'), findsNothing);
      expect(find.byType(Switch), findsNothing);
    });
  });
}
