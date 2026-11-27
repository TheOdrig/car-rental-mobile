import 'package:car_rental_mobile/src/dev_gallery/cases/profile-edit/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/profile_fixture_data.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_copy.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_edit_screen.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_validation.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_view_state.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_widgets.dart';
import 'package:car_rental_mobile/src/shared/presentation/notice_banner.dart';
import 'package:car_rental_mobile/src/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/phone_harness.dart';

final _expected = <String, List<String>>{
  'default': [
    ProfileCopy.profileTitle,
    'Jordan Rivers',
    'jordan.rivers@example.com',
    '@jrivers',
    ProfileCopy.removePhoto,
  ],
  'no-photo': ['JR'],
  'email-not-verified': ['Jordan Rivers'],
  'loading': [ProfileCopy.profileTitle],
  'load-error': [
    ProfileCopy.loadErrorTitle,
    ProfileCopy.loadErrorFallback,
    ProfileCopy.tryAgain,
  ],
  'avatar-uploading': [ProfileCopy.removePhoto],
  'avatar-removing': [ProfileCopy.removePhoto],
  'avatar-invalid-type': [ProfileCopy.avatarInvalidType],
  'avatar-too-large': [ProfileCopy.avatarTooLarge],
  'avatar-upload-failed': [
    ProfileCopy.avatarUploadError,
    ProfileCopy.avatarStoreFallback,
  ],
  'avatar-uploaded': [ProfileCopy.avatarUploadSuccess],
  'avatar-removed': [ProfileCopy.avatarDeleteSuccess, 'JR'],
  'saving': ['Jordan Rivers'],
  'validation': ['Jordan Rivers'],
  'server-validation': [ProfileCopy.updateError, 'Validation failed'],
  'save-failed': [ProfileCopy.updateError, 'An unexpected error occurred'],
  'saved': [ProfileCopy.updateSuccess, 'Jordan Rivers-Hale'],
};

ProfileEditScreen _screen(
  ProfileEditViewState state, {
  ValueChanged<ProfileFormData>? onSave,
  VoidCallback? onChangePhoto,
  VoidCallback? onRemovePhoto,
  VoidCallback? onRetry,
}) {
  return ProfileEditScreen(
    state: state,
    imageBuilder: fixtureImageBuilder,
    onBack: () {},
    onRetry: onRetry ?? () {},
    onSave: onSave ?? (_) {},
    onChangePhoto: onChangePhoto ?? () {},
    onRemovePhoto: onRemovePhoto ?? () {},
  );
}

FilledButton _saveButton(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byType(FilledButton));

void main() {
  defineStateRenderTests(profileEditScreen, _expected);

  group('PRF-01 form states at full height', () {
    final formTexts = <String, List<String>>{
      'default': [
        ProfileCopy.personalInformation,
        ProfileCopy.firstNameLabel,
        ProfileCopy.lastNameLabel,
        ProfileCopy.emailLabel,
        ProfileCopy.emailHint,
        ProfileCopy.verified,
        ProfileCopy.phoneLabel,
        ProfileCopy.phoneHint,
        ProfileCopy.saveChanges,
      ],
      'email-not-verified': [ProfileCopy.notVerified],
      'saving': [ProfileCopy.saveChanges],
      'validation': [ProfileCopy.lastNameTooLong, ProfileCopy.phoneInvalid],
      'server-validation': ['must match the expected phone pattern'],
    };
    formTexts.forEach((id, texts) {
      testWidgets(id, (tester) async {
        await pumpPhoneWidget(
          tester,
          Builder(builder: profileEditScreen.stateOf(id).builder),
          height: 1800,
        );
        expect(tester.takeException(), isNull);
        for (final text in texts) {
          expect(find.text(text), findsWidgets, reason: text);
        }
      });
    });
  });

  group('PRF-01 form', () {
    testWidgets('Save is disabled until a field changes', (tester) async {
      await pumpPhoneWidget(
        tester,
        _screen(ProfileEditViewState(profile: fixtureProfile)),
        height: 1600,
      );
      expect(_saveButton(tester).onPressed, isNull);
      await tester.enterText(find.byType(TextField).first, 'Jo');
      await tester.pump();
      expect(_saveButton(tester).onPressed, isNotNull);
      await tester.enterText(find.byType(TextField).first, 'Jordan');
      await tester.pump();
      expect(_saveButton(tester).onPressed, isNull);
    });

    testWidgets('Save sends the typed form', (tester) async {
      ProfileFormData? sent;
      await pumpPhoneWidget(
        tester,
        _screen(
          ProfileEditViewState(profile: fixtureProfile),
          onSave: (form) => sent = form,
        ),
        height: 1600,
      );
      await tester.enterText(find.byType(TextField).at(1), 'Rivers-Hale');
      await tester.enterText(find.byType(TextField).at(3), '+90 555 000 11 22');
      await tester.pump();
      await tester.tap(find.text(ProfileCopy.saveChanges));
      expect(sent?.firstName, 'Jordan');
      expect(sent?.lastName, 'Rivers-Hale');
      expect(sent?.phone, '+90 555 000 11 22');
    });

    testWidgets('the email field is read only', (tester) async {
      await pumpPhoneWidget(
        tester,
        _screen(ProfileEditViewState(profile: fixtureProfile)),
        height: 1600,
      );
      final email = tester.widget<TextField>(find.byType(TextField).at(2));
      expect(email.enabled, isFalse);
      expect(email.controller?.text, 'jordan.rivers@example.com');
    });

    testWidgets('no badge when the API does not say', (tester) async {
      await pumpPhoneWidget(
        tester,
        _screen(
          const ProfileEditViewState(
            profile: ProfileDetails(id: 1, username: 'sam', email: 'a@b.co'),
          ),
        ),
        height: 1600,
      );
      expect(find.text(ProfileCopy.verified), findsNothing);
      expect(find.text(ProfileCopy.notVerified), findsNothing);
    });

    testWidgets('fields are locked while saving', (tester) async {
      await pumpPhoneWidget(
        tester,
        _screen(ProfileEditViewState(profile: fixtureProfile, saving: true)),
        height: 1600,
      );
      expect(_saveButton(tester).onPressed, isNull);
      expect(
        tester.widget<TextField>(find.byType(TextField).first).enabled,
        isFalse,
      );
    });
  });

  group('quality pass', () {
    testWidgets('a new result scrolls back to the top of the form', (
      tester,
    ) async {
      await pumpPhoneWidget(
        tester,
        _screen(ProfileEditViewState(profile: fixtureProfile)),
        height: 500,
      );
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(scrollable.position.pixels, greaterThan(0));

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: _screen(
            ProfileEditViewState(
              profile: fixtureProfile,
              note: const ResultNote.success(ProfileCopy.updateSuccess),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .pixels,
        0,
      );
      expect(find.text(ProfileCopy.updateSuccess), findsOneWidget);
    });

    testWidgets('leaving with unsaved changes asks to discard', (tester) async {
      var left = 0;
      await pumpPhoneWidget(
        tester,
        ProfileEditScreen(
          state: ProfileEditViewState(profile: fixtureProfile),
          imageBuilder: fixtureImageBuilder,
          onBack: () => left++,
          onRetry: () {},
          onSave: (_) {},
          onChangePhoto: () {},
          onRemovePhoto: () {},
        ),
        height: 1600,
      );
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(left, 1);

      await tester.enterText(find.widgetWithText(TextField, 'Rivers'), 'Hale');
      await tester.pump();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text(ProfileCopy.discardTitle), findsOneWidget);
      expect(find.text(ProfileCopy.discardMessage), findsOneWidget);
      await tester.tap(find.text(ProfileCopy.discardKeep));
      await tester.pumpAndSettle();
      expect(left, 1);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(ProfileCopy.discardConfirm));
      await tester.pumpAndSettle();
      expect(left, 2);
    });

    testWidgets('errors update as the user types after the first submit', (
      tester,
    ) async {
      await pumpPhoneWidget(
        tester,
        _screen(ProfileEditViewState(profile: fixtureProfile)),
        height: 1600,
      );
      await tester.enterText(find.byType(TextField).at(3), '1');
      await tester.pump();
      expect(find.text(ProfileCopy.phoneInvalid), findsNothing);
      await tester.tap(find.text(ProfileCopy.saveChanges));
      await tester.pump();
      await tester.enterText(find.byType(TextField).at(3), '12');
      await tester.pumpAndSettle();
      expect(find.text(ProfileCopy.phoneInvalid), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(3), '5550100');
      await tester.pumpAndSettle();
      expect(find.text(ProfileCopy.phoneInvalid), findsNothing);
    });
  });

  group('PRF-03 avatar', () {
    testWidgets('the camera button asks for a photo, Remove Photo removes', (
      tester,
    ) async {
      final calls = <String>[];
      await pumpPhoneWidget(
        tester,
        _screen(
          ProfileEditViewState(profile: fixtureProfile),
          onChangePhoto: () => calls.add('change'),
          onRemovePhoto: () => calls.add('remove'),
        ),
        height: 1600,
      );
      await tester.tap(find.byIcon(Icons.photo_camera_outlined));
      await tester.tap(find.text(ProfileCopy.removePhoto));
      await tester.pumpAndSettle();
      expect(calls, ['change']);
      expect(find.text(ProfileCopy.removePhotoTitle), findsOneWidget);
      expect(find.text(ProfileCopy.removePhotoMessage), findsOneWidget);
      await tester.tap(find.text(ProfileCopy.removePhotoCancel));
      await tester.pumpAndSettle();
      expect(calls, ['change']);
      await tester.tap(find.text(ProfileCopy.removePhoto));
      await tester.pumpAndSettle();
      await tester.tap(find.text(ProfileCopy.removePhotoConfirm));
      await tester.pumpAndSettle();
      expect(calls, ['change', 'remove']);
    });

    testWidgets('no Remove Photo without a photo', (tester) async {
      await pumpPhoneWidget(
        tester,
        _screen(ProfileEditViewState(profile: fixtureProfileNoPhoto)),
        height: 1600,
      );
      expect(find.text(ProfileCopy.removePhoto), findsNothing);
    });

    testWidgets('both avatar actions are locked while a request runs', (
      tester,
    ) async {
      final calls = <String>[];
      await pumpPhoneWidget(
        tester,
        _screen(
          ProfileEditViewState(
            profile: fixtureProfile,
            avatarBusy: AvatarBusy.uploading,
          ),
          onChangePhoto: () => calls.add('change'),
          onRemovePhoto: () => calls.add('remove'),
        ),
        height: 1600,
      );
      await tester.tap(find.byIcon(Icons.photo_camera_outlined));
      await tester.tap(find.text(ProfileCopy.removePhoto));
      expect(calls, isEmpty);
    });

    testWidgets('the picture has the web label', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPhoneWidget(
        tester,
        _screen(ProfileEditViewState(profile: fixtureProfile)),
        height: 1600,
      );
      await tester.pump();
      expect(
        tester.getSemantics(find.byType(ProfileAvatar)).label,
        contains(ProfileCopy.profilePicture),
      );
      expect(find.byTooltip(ProfileCopy.changePicture), findsOneWidget);
      semantics.dispose();
    });
  });

  group('load error', () {
    testWidgets('shows the API message when there is one and retries', (
      tester,
    ) async {
      var retries = 0;
      await pumpPhoneWidget(
        tester,
        _screen(
          const ProfileEditViewState(
            status: ProfileLoadStatus.failure,
            loadErrorMessage: 'Service unavailable',
          ),
          onRetry: () => retries++,
        ),
      );
      expect(find.text('Service unavailable'), findsOneWidget);
      expect(find.text(ProfileCopy.loadErrorFallback), findsNothing);
      await tester.tap(find.text(ProfileCopy.tryAgain));
      expect(retries, 1);
    });
  });

  group('stress', () {
    final long = ProfileDetails(
      id: 1,
      username: 'u' * 60,
      email: '${'mail' * 20}@example-company.example',
      firstName: 'F' * 50,
      lastName: 'L' * 50,
      phone: '+123456789012345',
      avatarUrl: profileAvatarUrl,
      emailVerified: false,
    );
    for (final scale in const [1.0, 1.5]) {
      for (final dark in const [false, true]) {
        testWidgets('long values $scale $dark', (tester) async {
          await pumpPhoneWidget(
            tester,
            _screen(
              ProfileEditViewState(
                profile: long,
                phoneError: 'x' * 200,
                firstNameError: 'y' * 200,
              ),
            ),
            textScale: scale,
            dark: dark,
            height: 3000,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
