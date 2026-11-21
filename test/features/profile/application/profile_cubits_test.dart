import 'dart:async';
import 'dart:typed_data';

import 'package:car_rental_mobile/src/features/profile/application/account_cubit.dart';
import 'package:car_rental_mobile/src/features/profile/application/change_password_cubit.dart';
import 'package:car_rental_mobile/src/features/profile/application/profile_changes.dart';
import 'package:car_rental_mobile/src/features/profile/application/profile_edit_cubit.dart';
import 'package:car_rental_mobile/src/features/profile/domain/avatar_picker.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_failure.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_profile_repository.dart';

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

PickedAvatar _picked({
  String mime = 'image/png',
  int size = 1000,
  Uint8List? bytes,
}) => PickedAvatar(
  name: 'me.png',
  mimeType: mime,
  sizeBytes: size,
  read: () async => bytes ?? Uint8List.fromList([1, 2, 3]),
);

void main() {
  late FakeProfileRepository repo;
  late FakeAvatarPicker picker;
  late ProfileChanges changes;
  late List<ProfileDetails> broadcast;

  ProfileEditCubit cubit() =>
      ProfileEditCubit(repository: repo, picker: picker, changes: changes);

  Future<ProfileEditCubit> loaded() async {
    final c = cubit();
    await c.load();
    return c;
  }

  setUp(() {
    repo = FakeProfileRepository()..onProfile = () async => _profile;
    picker = FakeAvatarPicker();
    changes = ProfileChanges();
    broadcast = [];
    changes.stream.listen(broadcast.add);
  });

  group('PRF-01 ProfileEditCubit load', () {
    test('loads the profile and shares it with the account', () async {
      final c = await loaded();
      await Future<void>.delayed(Duration.zero);

      expect(c.state.phase, ProfileEditPhase.ready);
      expect(c.state.profile, _profile);
      expect(broadcast, [_profile]);
    });

    test('a failed load keeps the API message and Try Again reloads', () async {
      repo.onProfile = () => Future.error(
        const ProfileUnknownFailure(statusCode: 500, message: 'Server said no'),
      );
      final c = cubit();

      await c.load();

      expect(c.state.phase, ProfileEditPhase.failure);
      expect(c.state.loadMessage, 'Server said no');

      repo.onProfile = () async => _profile;
      await c.load();
      expect(c.state.phase, ProfileEditPhase.ready);
    });

    test('a network failure uses the fallback message', () async {
      repo.onProfile = () => Future.error(const ProfileNetworkFailure());
      final c = cubit();

      await c.load();

      expect(c.state.phase, ProfileEditPhase.failure);
      expect(c.state.loadMessage, isNull);
    });
  });

  group('PRF-01 ProfileEditCubit save', () {
    test('a valid save sends the form and replaces the profile', () async {
      final saved = _profile.withAvatar(_profile.avatarUrl);
      repo.onUpdate = (_) async => saved;
      final c = await loaded();

      await c.save(
        const ProfileUpdate(
          firstName: 'Jordan',
          lastName: 'Rivers-Hale',
          phone: '+90 555 987-65 43',
        ),
      );

      expect(repo.updates.single.lastName, 'Rivers-Hale');
      expect(c.state.saving, isFalse);
      expect(c.state.notice?.kind, ProfileNoticeKind.saved);
      expect(c.state.profile, saved);
    });

    test('invalid fields are blocked on the device before sending', () async {
      final c = await loaded();

      await c.save(ProfileUpdate(lastName: 'R' * 51, phone: '12'));

      expect(repo.updates, isEmpty);
      expect(c.state.issues.lastName, ProfileFieldIssue.lastNameTooLong);
      expect(c.state.issues.phone, ProfileFieldIssue.phoneInvalid);
      expect(c.state.notice, isNull);
    });

    test('server validation errors land on their fields', () async {
      repo.onUpdate = (_) => Future.error(
        const ProfileValidationFailure(
          message: 'Validation failed',
          fieldErrors: {'phone': 'must match the expected phone pattern'},
        ),
      );
      final c = await loaded();

      await c.save(const ProfileUpdate(phone: '+905551234568'));

      expect(c.state.serverErrors['phone'], contains('expected phone'));
      expect(c.state.notice?.kind, ProfileNoticeKind.saveFailed);
      expect(c.state.notice?.message, 'Validation failed');
      expect(c.state.saving, isFalse);
    });

    test(
      'any other failure keeps the form and shows the generic note',
      () async {
        repo.onUpdate = (_) => Future.error(const ProfileNetworkFailure());
        final c = await loaded();

        await c.save(const ProfileUpdate(firstName: 'Jordan'));

        expect(c.state.notice?.kind, ProfileNoticeKind.saveFailed);
        expect(c.state.notice?.message, isNull);
        expect(c.state.profile, _profile);
      },
    );

    test('a second save while one is in flight is ignored', () async {
      final gate = Completer<ProfileDetails>();
      repo.onUpdate = (_) => gate.future;
      final c = await loaded();

      final first = c.save(const ProfileUpdate(firstName: 'A'));
      await c.save(const ProfileUpdate(firstName: 'B'));
      gate.complete(_profile);
      await first;

      expect(repo.updates, hasLength(1));
    });
  });

  group('PRF-03 ProfileEditCubit avatar', () {
    test('D-27 a wrong type is refused on the device', () async {
      picker.onPick = () async => _picked(mime: 'image/heic');
      final c = await loaded();

      await c.changePhoto();

      expect(repo.uploads, isEmpty);
      expect(c.state.notice?.kind, ProfileNoticeKind.avatarInvalidType);
      expect(c.state.avatar, AvatarActivity.none);
    });

    test('D-27 5 MB is allowed and one byte more is refused', () async {
      repo.onUpload = (_) async => '/api/v1/files/avatars/new.png';
      final c = await loaded();

      picker.onPick = () async => _picked(size: maxAvatarBytes);
      await c.changePhoto();
      expect(repo.uploads, hasLength(1));

      picker.onPick = () async => _picked(size: maxAvatarBytes + 1);
      await c.changePhoto();
      expect(repo.uploads, hasLength(1));
      expect(c.state.notice?.kind, ProfileNoticeKind.avatarTooLarge);
    });

    test('a cancelled picker changes nothing', () async {
      final c = await loaded();

      await c.changePhoto();

      expect(picker.picks, 1);
      expect(c.state.notice, isNull);
      expect(repo.uploads, isEmpty);
    });

    test('a picker error is an upload failure', () async {
      picker.onPick = () => Future.error(StateError('denied'));
      final c = await loaded();

      await c.changePhoto();

      expect(c.state.notice?.kind, ProfileNoticeKind.avatarUploadFailed);
    });

    test('an upload sets the new avatar, then re-reads the profile', () async {
      const fresh = ProfileDetails(
        id: 41,
        username: 'jrivers',
        avatarUrl: '/api/v1/files/avatars/new.png',
      );
      picker.onPick = () async => _picked();
      repo.onUpload = (file) async => '/api/v1/files/avatars/new.png';
      final c = await loaded();
      repo.onProfile = () async => fresh;

      await c.changePhoto();
      await Future<void>.delayed(Duration.zero);

      expect(repo.uploads.single.name, 'me.png');
      expect(repo.uploads.single.mimeType, 'image/png');
      expect(repo.uploads.single.bytes, [1, 2, 3]);
      expect(c.state.notice?.kind, ProfileNoticeKind.avatarUploaded);
      expect(c.state.profile, fresh);
      expect(c.state.avatar, AvatarActivity.none);
      expect(broadcast.last, fresh);
    });

    test('a failed re-read keeps the avatar from the upload answer', () async {
      picker.onPick = () async => _picked();
      repo.onUpload = (file) async => '/api/v1/files/avatars/new.png';
      final c = await loaded();
      repo.onProfile = () => Future.error(const ProfileNetworkFailure());

      await c.changePhoto();

      expect(c.state.profile?.avatarUrl, '/api/v1/files/avatars/new.png');
      expect(c.state.notice?.kind, ProfileNoticeKind.avatarUploaded);
    });

    test('an API rejection keeps its message', () async {
      picker.onPick = () async => _picked();
      repo.onUpload = (_) => Future.error(
        const AvatarRejectedFailure(message: 'Invalid file type'),
      );
      final c = await loaded();

      await c.changePhoto();

      expect(c.state.notice?.kind, ProfileNoticeKind.avatarUploadFailed);
      expect(c.state.notice?.message, 'Invalid file type');
      expect(c.state.profile, _profile);
    });

    test('an unreachable API shows the fallback upload failure', () async {
      picker.onPick = () async => _picked();
      repo.onUpload = (_) => Future.error(const ProfileNetworkFailure());
      final c = await loaded();

      await c.changePhoto();

      expect(c.state.notice?.kind, ProfileNoticeKind.avatarUploadFailed);
      expect(c.state.notice?.message, isNull);
    });

    test('removing clears the avatar and re-reads the profile', () async {
      final c = await loaded();
      repo.onProfile = () async => _profile.withAvatar(null);

      await c.removePhoto();

      expect(repo.removeCalls, 1);
      expect(c.state.profile?.hasAvatar, isFalse);
      expect(c.state.notice?.kind, ProfileNoticeKind.avatarRemoved);
    });

    test('a failed removal keeps the avatar and says so', () async {
      repo.onRemove = () => Future.error(const ProfileNetworkFailure());
      final c = await loaded();

      await c.removePhoto();

      expect(c.state.profile?.hasAvatar, isTrue);
      expect(c.state.notice?.kind, ProfileNoticeKind.avatarRemoveFailed);
      expect(c.state.avatar, AvatarActivity.none);
    });

    test('nothing starts while another change is running', () async {
      final gate = Completer<void>();
      repo.onRemove = () => gate.future;
      final c = await loaded();

      final removing = c.removePhoto();
      picker.onPick = () async => _picked();
      await c.changePhoto();
      gate.complete();
      await removing;

      expect(picker.picks, 0);
    });
  });

  group('PRF-02 ChangePasswordCubit', () {
    late int signOuts;
    var epoch = 0;

    ChangePasswordCubit password({Duration hold = Duration.zero}) =>
        ChangePasswordCubit(
          repository: repo,
          signOut: () async => signOuts++,
          sessionEpoch: () => epoch,
          successHold: hold,
        );

    setUp(() {
      signOuts = 0;
      epoch = 0;
    });

    test(
      'D-28 a mismatch is blocked on the device and nothing is sent',
      () async {
        final c = password();

        await c.submit(
          current: 'old-secret-1',
          next: 'new-secret-22',
          confirm: 'x',
        );

        expect(repo.passwords, isEmpty);
        expect(c.state.issues.confirm, PasswordIssue.mismatch);
      },
    );

    test('short, missing and over-long values are blocked', () async {
      final c = password();

      await c.submit(current: '', next: 'short', confirm: '');
      expect(c.state.issues.current, PasswordIssue.currentRequired);
      expect(c.state.issues.next, PasswordIssue.newTooShort);
      expect(c.state.issues.confirm, PasswordIssue.confirmRequired);

      final long = 'a' * 73;
      await c.submit(current: long, next: long, confirm: long);
      expect(c.state.issues.next, PasswordIssue.tooLong);
      expect(repo.passwords, isEmpty);
    });

    test('D-29 a success shows the message, then signs out once', () async {
      final c = password(hold: const Duration(milliseconds: 20));

      final run = c.submit(
        current: 'old-secret-1',
        next: 'new-secret-22',
        confirm: 'new-secret-22',
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));

      expect(c.state.succeeded, isTrue);
      expect(signOuts, 0);
      expect(repo.passwords.single, ('old-secret-1', 'new-secret-22'));

      await run;
      expect(signOuts, 1);

      await c.submit(
        current: 'old-secret-1',
        next: 'new-secret-22',
        confirm: 'new-secret-22',
      );
      expect(repo.passwords, hasLength(1));
    });

    test(
      'D-29 a session that changed during the hold is not signed out',
      () async {
        final c = password(hold: const Duration(milliseconds: 20));

        final run = c.submit(
          current: 'old-secret-1',
          next: 'new-secret-22',
          confirm: 'new-secret-22',
        );
        await Future<void>.delayed(const Duration(milliseconds: 5));
        epoch++;
        await run;

        expect(signOuts, 0);
      },
    );

    test('D-29 a closed cubit still signs out an unchanged session', () async {
      final c = password(hold: const Duration(milliseconds: 20));

      final run = c.submit(
        current: 'old-secret-1',
        next: 'new-secret-22',
        confirm: 'new-secret-22',
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await c.close();
      await run;

      expect(signOuts, 1);
    });

    test('a blank current password counts as missing', () async {
      final c = password();

      await c.submit(
        current: '   ',
        next: 'new-secret-22',
        confirm: 'new-secret-22',
      );

      expect(c.state.issues.current, PasswordIssue.currentRequired);
      expect(repo.passwords, isEmpty);
    });

    test('the current password being wrong is its own result', () async {
      repo.onPassword = (_, _) =>
          Future.error(const PasswordIncorrectFailure());
      final c = password();

      await c.submit(
        current: 'wrong-one-1',
        next: 'new-secret-22',
        confirm: 'new-secret-22',
      );

      expect(c.state.result, PasswordResult.incorrectCurrent);
      expect(signOuts, 0);
    });

    test('the same password keeps the API message', () async {
      repo.onPassword = (_, _) => Future.error(
        const PasswordRejectedFailure(
          message: 'New password must be different from current password',
        ),
      );
      final c = password();

      await c.submit(
        current: 'same-secret-1',
        next: 'same-secret-1',
        confirm: 'same-secret-1',
      );

      expect(c.state.result, PasswordResult.rejected);
      expect(c.state.message, contains('must be different'));
      expect(signOuts, 0);
    });

    test('a network or server failure is the generic failure', () async {
      repo.onPassword = (_, _) => Future.error(const ProfileNetworkFailure());
      final c = password();

      await c.submit(
        current: 'old-secret-1',
        next: 'new-secret-22',
        confirm: 'new-secret-22',
      );

      expect(c.state.result, PasswordResult.failed);
      expect(signOuts, 0);
      expect(c.state.submitting, isFalse);
    });
  });

  group('AccountCubit', () {
    const initial = ProfileDetails(id: 41, username: 'jrivers');

    test(
      'starts from the session identity and refreshes the profile',
      () async {
        final c = AccountCubit(
          initial: initial,
          repository: repo,
          changes: changes,
        );
        expect(c.state.hasAvatar, isFalse);

        await c.refresh();

        expect(c.state, _profile);
      },
    );

    test('a failed refresh keeps what is shown', () async {
      repo.onProfile = () => Future.error(const ProfileNetworkFailure());
      final c = AccountCubit(
        initial: initial,
        repository: repo,
        changes: changes,
      );

      await c.refresh();

      expect(c.state, initial);
    });

    test('a saved profile or avatar change reaches the account', () async {
      final c = AccountCubit(
        initial: initial,
        repository: repo,
        changes: changes,
      );

      changes.notify(_profile.withAvatar('/api/v1/files/avatars/new.png'));
      await Future<void>.delayed(Duration.zero);

      expect(c.state.avatarUrl, '/api/v1/files/avatars/new.png');
    });

    test('a stale refresh never overwrites a newer change', () async {
      final gate = Completer<ProfileDetails>();
      repo.onProfile = () => gate.future;
      final c = AccountCubit(
        initial: initial,
        repository: repo,
        changes: changes,
      );

      final refreshing = c.refresh();
      changes.notify(_profile.withAvatar('/api/v1/files/avatars/newer.png'));
      await Future<void>.delayed(Duration.zero);
      gate.complete(_profile);
      await refreshing;

      expect(c.state.avatarUrl, '/api/v1/files/avatars/newer.png');
    });
  });
}
