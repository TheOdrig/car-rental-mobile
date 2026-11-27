import 'dart:async';
import 'dart:typed_data';

import 'package:car_rental_mobile/src/features/profile/application/account_cubit.dart';
import 'package:car_rental_mobile/src/features/profile/application/change_password_cubit.dart';
import 'package:car_rental_mobile/src/features/profile/application/profile_changes.dart';
import 'package:car_rental_mobile/src/features/profile/application/profile_edit_cubit.dart';
import 'package:car_rental_mobile/src/features/profile/domain/avatar_picker.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_failure.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/account_page.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/change_password_page.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_copy.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_edit_page.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/secure_image.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/secure_image_view.dart';
import 'package:car_rental_mobile/src/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_profile_repository.dart';
import '../../../support/fake_secure_image_loader.dart';

const _profile = ProfileDetails(
  id: 41,
  username: 'jrivers',
  email: 'jordan.rivers@example.com',
  firstName: 'Jordan',
  lastName: 'Rivers',
  phone: '+905551234567',
  avatarUrl: '/api/v1/files/avatars/old.png',
  emailVerified: true,
);

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  double height = 844,
}) async {
  tester.view.physicalSize = Size(390, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: child));
  await tester.pumpAndSettle();
}

void main() {
  late FakeProfileRepository repo;
  late FakeAvatarPicker picker;
  late FakeSecureImageLoader loader;
  late ProfileChanges changes;
  late SecureImageBuilder builder;

  setUp(() {
    repo = FakeProfileRepository()..onProfile = () async => _profile;
    picker = FakeAvatarPicker();
    loader = FakeSecureImageLoader();
    changes = ProfileChanges();
    builder = secureImageBuilder(loader);
  });

  group('SecureImageView D-34', () {
    testWidgets('shows the loading tile, then the picture', (tester) async {
      final gate = Completer<Uint8List>();
      loader.onLoad = (_) => gate.future;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: SizedBox(
              width: 80,
              height: 80,
              child: SecureImageView(
                loader: loader,
                url: '/api/v1/files/avatars/a.png',
                placeholders: const SecureImagePlaceholders(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(Image), findsNothing);

      gate.complete(tinyPng);
      await tester.pumpAndSettle();

      expect(find.byType(Image), findsOneWidget);
      expect(loader.loads, ['/api/v1/files/avatars/a.png']);
    });

    testWidgets('tiles decode at the laid-out size, not full resolution', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 80,
                height: 80,
                child: SecureImageView(
                  loader: loader,
                  url: '/api/v1/files/avatars/a.png',
                  placeholders: const SecureImagePlaceholders(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final provider = tester.widget<Image>(find.byType(Image)).image;
      expect(provider, isA<ResizeImage>());
      expect((provider as ResizeImage).width, 160);
    });

    testWidgets('the full-resolution scope decodes the original', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SecureImageFit(
              fit: BoxFit.contain,
              fullResolution: true,
              child: SecureImageView(
                loader: loader,
                url: '/api/v1/files/damage-photos/a.png',
                placeholders: const SecureImagePlaceholders(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.widget<Image>(find.byType(Image)).image,
        isNot(isA<ResizeImage>()),
      );
    });

    testWidgets('shows the broken tile when the load fails', (tester) async {
      loader.onLoad = (_) => Future.error(StateError('401'));
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: SizedBox(
              width: 80,
              height: 80,
              child: SecureImageView(
                loader: loader,
                url: '/api/v1/files/avatars/a.png',
                placeholders: const SecureImagePlaceholders(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('a rebuild with the same URL does not fetch again', (
      tester,
    ) async {
      Widget view(String url) => MaterialApp(
        home: Scaffold(
          body: SecureImageView(
            loader: loader,
            url: url,
            placeholders: const SecureImagePlaceholders(),
          ),
        ),
      );
      await tester.pumpWidget(view('/api/v1/files/avatars/a.png'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(view('/api/v1/files/avatars/a.png'));
      await tester.pumpAndSettle();
      expect(loader.loads, hasLength(1));

      await tester.pumpWidget(view('/api/v1/files/avatars/b.png'));
      await tester.pumpAndSettle();
      expect(loader.loads, hasLength(2));
    });
  });

  group('AccountPage PRF-01', () {
    testWidgets('shows the identity and opens each entry', (tester) async {
      final opened = <String>[];
      final cubit = AccountCubit(
        initial: _profile,
        repository: repo,
        changes: changes,
      );
      await _pump(
        tester,
        BlocProvider.value(
          value: cubit,
          child: AccountPage(
            imageBuilder: builder,
            onOpenProfile: () => opened.add('profile'),
            onOpenSecurity: () => opened.add('security'),
            onOpenDamages: () => opened.add('damages'),
            onLogout: () => opened.add('logout'),
          ),
        ),
      );

      expect(find.text('Jordan Rivers'), findsOneWidget);
      expect(find.text('@jrivers'), findsOneWidget);
      expect(loader.loads, ['/api/v1/files/avatars/old.png']);

      for (final label in [
        ProfileCopy.personalInfo,
        ProfileCopy.security,
        ProfileCopy.myDamages,
        ProfileCopy.logOut,
      ]) {
        await tester.tap(find.text(label));
      }
      expect(opened, ['profile', 'security', 'damages', 'logout']);
    });

    testWidgets('an avatar change loads the new picture', (tester) async {
      final cubit = AccountCubit(
        initial: _profile,
        repository: repo,
        changes: changes,
      );
      await _pump(
        tester,
        BlocProvider.value(
          value: cubit,
          child: AccountPage(
            imageBuilder: builder,
            onOpenProfile: () {},
            onOpenSecurity: () {},
            onOpenDamages: () {},
            onLogout: () {},
          ),
        ),
      );

      changes.notify(_profile.withAvatar('/api/v1/files/avatars/new.png'));
      await tester.pumpAndSettle();

      expect(loader.loads.last, '/api/v1/files/avatars/new.png');
    });

    testWidgets('the app resuming refreshes the profile', (tester) async {
      final cubit = AccountCubit(
        initial: const ProfileDetails(id: 41, username: 'jrivers'),
        repository: repo,
        changes: changes,
      );
      await _pump(
        tester,
        BlocProvider.value(
          value: cubit,
          child: AccountPage(
            imageBuilder: builder,
            onOpenProfile: () {},
            onOpenSecurity: () {},
            onOpenDamages: () {},
            onLogout: () {},
          ),
        ),
      );
      expect(repo.profileCalls, 0);

      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();

      expect(repo.profileCalls, 1);
      expect(find.text('Jordan Rivers'), findsOneWidget);
    });
  });

  group('ProfileEditPage PRF-01 PRF-03', () {
    Future<ProfileEditCubit> open(WidgetTester tester) async {
      final cubit = ProfileEditCubit(
        repository: repo,
        picker: picker,
        changes: changes,
      );
      unawaited(cubit.load());
      await _pump(
        tester,
        BlocProvider.value(
          value: cubit,
          child: ProfileEditPage(imageBuilder: builder, onBack: () {}),
        ),
        height: 1800,
      );
      return cubit;
    }

    testWidgets('loads into the fields and keeps Save off until a change', (
      tester,
    ) async {
      await open(tester);

      expect(find.text('Jordan'), findsWidgets);
      expect(find.widgetWithText(TextField, 'Rivers'), findsOneWidget);
      final save = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, ProfileCopy.saveChanges),
      );
      expect(save.onPressed, isNull);
    });

    testWidgets('saving sends the form and shows the success banner', (
      tester,
    ) async {
      repo.onUpdate = (update) async => _profile;
      await open(tester);

      await tester.enterText(
        find.widgetWithText(TextField, 'Rivers'),
        'Rivers-Hale',
      );
      await tester.pump();
      await tester.tap(find.text(ProfileCopy.saveChanges));
      await tester.pumpAndSettle();

      expect(repo.updates.single.lastName, 'Rivers-Hale');
      expect(find.text(ProfileCopy.updateSuccess), findsOneWidget);
    });

    testWidgets('a field over its limit shows the message and sends nothing', (
      tester,
    ) async {
      await open(tester);

      await tester.enterText(
        find.widgetWithText(TextField, 'Rivers'),
        'R' * 51,
      );
      await tester.pump();
      await tester.tap(find.text(ProfileCopy.saveChanges));
      await tester.pumpAndSettle();

      expect(repo.updates, isEmpty);
      expect(find.text(ProfileCopy.lastNameTooLong), findsOneWidget);
    });

    testWidgets('a server rejection shows the API note and field message', (
      tester,
    ) async {
      repo.onUpdate = (_) => Future.error(
        const ProfileValidationFailure(
          message: 'Validation failed',
          fieldErrors: {'phone': 'must match the expected phone pattern'},
        ),
      );
      await open(tester);

      await tester.enterText(
        find.widgetWithText(TextField, 'Rivers'),
        'Rivers-Hale',
      );
      await tester.pump();
      await tester.tap(find.text(ProfileCopy.saveChanges));
      await tester.pumpAndSettle();

      expect(find.text(ProfileCopy.updateError), findsOneWidget);
      expect(find.text('Validation failed'), findsOneWidget);
      expect(
        find.text('must match the expected phone pattern'),
        findsOneWidget,
      );
    });

    testWidgets('a failed load offers Try Again', (tester) async {
      repo.onProfile = () => Future.error(const ProfileNetworkFailure());
      await open(tester);

      expect(find.text(ProfileCopy.loadErrorTitle), findsOneWidget);
      expect(find.text(ProfileCopy.loadErrorFallback), findsOneWidget);

      repo.onProfile = () async => _profile;
      await tester.tap(find.text(ProfileCopy.tryAgain));
      await tester.pumpAndSettle();

      expect(find.text(ProfileCopy.personalInformation), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Rivers'), findsOneWidget);
    });

    testWidgets('a picked picture uploads and shows the banner', (
      tester,
    ) async {
      picker.onPick = () async => PickedAvatar(
        name: 'me.png',
        mimeType: 'image/png',
        sizeBytes: 3,
        read: () async => Uint8List.fromList([1, 2, 3]),
      );
      repo.onUpload = (_) async => '/api/v1/files/avatars/new.png';
      await open(tester);

      await tester.tap(find.byTooltip(ProfileCopy.changePicture));
      await tester.pumpAndSettle();

      expect(repo.uploads, hasLength(1));
      expect(find.text(ProfileCopy.avatarUploadSuccess), findsOneWidget);
    });

    testWidgets('a wrong file type shows the web message', (tester) async {
      picker.onPick = () async => PickedAvatar(
        name: 'doc.heic',
        mimeType: 'image/heic',
        sizeBytes: 3,
        read: () async => Uint8List(3),
      );
      await open(tester);

      await tester.tap(find.byTooltip(ProfileCopy.changePicture));
      await tester.pumpAndSettle();

      expect(repo.uploads, isEmpty);
      expect(find.text(ProfileCopy.avatarInvalidType), findsOneWidget);
    });

    testWidgets('a file over 5 MB shows the web size message', (tester) async {
      picker.onPick = () async => PickedAvatar(
        name: 'big.png',
        mimeType: 'image/png',
        sizeBytes: 5 * 1024 * 1024 + 1,
        read: () async => Uint8List(3),
      );
      await open(tester);

      await tester.tap(find.byTooltip(ProfileCopy.changePicture));
      await tester.pumpAndSettle();

      expect(repo.uploads, isEmpty);
      expect(find.text(ProfileCopy.avatarTooLarge), findsOneWidget);
    });

    testWidgets('Remove Photo clears the avatar', (tester) async {
      await open(tester);
      repo.onProfile = () async => _profile.withAvatar(null);

      await tester.tap(find.text(ProfileCopy.removePhoto));
      await tester.pumpAndSettle();
      expect(repo.removeCalls, 0);
      await tester.tap(find.text(ProfileCopy.removePhotoConfirm));
      await tester.pumpAndSettle();

      expect(repo.removeCalls, 1);
      expect(find.text(ProfileCopy.avatarDeleteSuccess), findsOneWidget);
      expect(find.text(ProfileCopy.removePhoto), findsNothing);
    });
  });

  group('ChangePasswordPage PRF-02', () {
    late int signOuts;

    Future<void> open(WidgetTester tester) async {
      signOuts = 0;
      final cubit = ChangePasswordCubit(
        repository: repo,
        signOut: () async => signOuts++,
        sessionEpoch: () => 0,
        successHold: Duration.zero,
      );
      await _pump(
        tester,
        BlocProvider.value(
          value: cubit,
          child: ChangePasswordPage(onBack: () {}),
        ),
      );
    }

    Future<void> fill(
      WidgetTester tester,
      String current,
      String next,
      String confirm,
    ) async {
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), current);
      await tester.enterText(fields.at(1), next);
      await tester.enterText(fields.at(2), confirm);
      await tester.pump();
    }

    testWidgets('a mismatch is shown and nothing is sent', (tester) async {
      await open(tester);

      await fill(tester, 'old-secret-1', 'new-secret-22', 'other');
      await tester.tap(find.text(ProfileCopy.updatePassword));
      await tester.pumpAndSettle();

      expect(find.text(ProfileCopy.passwordsMismatch), findsOneWidget);
      expect(repo.passwords, isEmpty);
    });

    testWidgets(
      'D-29 success shows the message, clears the form and signs out',
      (tester) async {
        await open(tester);

        await fill(tester, 'old-secret-1', 'new-secret-22', 'new-secret-22');
        await tester.tap(find.text(ProfileCopy.updatePassword));
        await tester.pumpAndSettle();

        expect(find.text(ProfileCopy.passwordChangeSuccess), findsOneWidget);
        expect(signOuts, 1);
        for (final field in tester.widgetList<TextField>(
          find.byType(TextField),
        )) {
          expect(field.controller!.text, isEmpty);
        }
      },
    );

    testWidgets('D-29 Back is blocked while the success message is shown', (
      tester,
    ) async {
      signOuts = 0;
      var backs = 0;
      final cubit = ChangePasswordCubit(
        repository: repo,
        signOut: () async => signOuts++,
        sessionEpoch: () => 0,
        successHold: const Duration(seconds: 5),
      );
      await _pump(
        tester,
        BlocProvider.value(
          value: cubit,
          child: ChangePasswordPage(onBack: () => backs++),
        ),
      );
      await fill(tester, 'old-secret-1', 'new-secret-22', 'new-secret-22');
      await tester.tap(find.text(ProfileCopy.updatePassword));
      await tester.pump();
      await tester.pump();

      expect(find.text(ProfileCopy.passwordChangeSuccess), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pump();
      expect(backs, 0);
      final pop =
          tester.widgetList(find.byWidgetPredicate((w) => w is PopScope)).single
              as PopScope;
      expect(pop.canPop, isFalse);

      await tester.pump(const Duration(seconds: 6));
      expect(signOuts, 1);
    });

    testWidgets('a wrong current password uses the approved title', (
      tester,
    ) async {
      repo.onPassword = (_, _) =>
          Future.error(const PasswordIncorrectFailure());
      await open(tester);

      await fill(tester, 'wrong-one-1', 'new-secret-22', 'new-secret-22');
      await tester.tap(find.text(ProfileCopy.updatePassword));
      await tester.pumpAndSettle();

      expect(find.text(ProfileCopy.incorrectCurrentTitle), findsOneWidget);
      expect(find.text(ProfileCopy.incorrectCurrentMessage), findsOneWidget);
      expect(signOuts, 0);
    });

    testWidgets('the same password shows the API message and keeps the form', (
      tester,
    ) async {
      repo.onPassword = (_, _) => Future.error(
        const PasswordRejectedFailure(
          message: 'New password must be different from current password',
        ),
      );
      await open(tester);

      await fill(tester, 'same-secret-1', 'same-secret-1', 'same-secret-1');
      await tester.tap(find.text(ProfileCopy.updatePassword));
      await tester.pumpAndSettle();

      expect(find.text(ProfileCopy.passwordChangeError), findsOneWidget);
      expect(
        find.text('New password must be different from current password'),
        findsOneWidget,
      );
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        'same-secret-1',
      );
    });

    testWidgets('a server failure shows the generic failure', (tester) async {
      repo.onPassword = (_, _) => Future.error(const ProfileNetworkFailure());
      await open(tester);

      await fill(tester, 'old-secret-1', 'new-secret-22', 'new-secret-22');
      await tester.tap(find.text(ProfileCopy.updatePassword));
      await tester.pumpAndSettle();

      expect(find.text(ProfileCopy.passwordChangeError), findsOneWidget);
      expect(find.text(ProfileCopy.unexpectedError), findsOneWidget);
    });
  });
}
