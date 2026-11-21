import 'dart:io';
import 'dart:typed_data';

import 'package:car_rental_mobile/src/features/profile/data/profile_settings_api.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_failure.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_repository.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_rules.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_http.dart';

Map<String, Object?> userJson({Map<String, Object?> extra = const {}}) => {
  'id': 41,
  'username': 'jrivers',
  'email': 'jordan.rivers@example.com',
  'firstName': 'Jordan',
  'lastName': 'Rivers',
  'phone': '+905551234567',
  'avatarUrl': '/api/v1/files/avatars/abc.png',
  'emailVerified': true,
  'roles': ['USER'],
  'active': true,
  ...extra,
};

ProfileSettingsApi _api(FakeAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
    ..httpClientAdapter = adapter;
  return ProfileSettingsApi(dio: dio);
}

Future<ProfileFailure> _failureOf(Future<Object?> call) async {
  try {
    await call;
  } on ProfileFailure catch (failure) {
    return failure;
  }
  throw StateError('expected a ProfileFailure');
}

ResponseBody _problem(
  int status,
  String code,
  String detail, {
  List<Map<String, String>>? errors,
}) => jsonBody(status, {
  'status': status,
  'code': code,
  'detail': detail,
  'errors': ?errors,
}, contentType: 'application/problem+json');

void main() {
  group('PRF-01 profile', () {
    test('reads GET /users/me/profile into ProfileDetails', () async {
      final adapter = FakeAdapter((_) async => jsonBody(200, userJson()));

      final profile = await _api(adapter).profile();

      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.path, '/api/v1/users/me/profile');
      expect(profile.username, 'jrivers');
      expect(profile.firstName, 'Jordan');
      expect(profile.phone, '+905551234567');
      expect(profile.avatarUrl, '/api/v1/files/avatars/abc.png');
      expect(profile.hasAvatar, isTrue);
      expect(profile.emailVerified, isTrue);
    });

    test('a profile without an avatar or names stays empty', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, {
          'id': 42,
          'username': 'sam',
          'avatarUrl': null,
          'firstName': ' ',
        }),
      );

      final profile = await _api(adapter).profile();

      expect(profile.hasAvatar, isFalse);
      expect(profile.firstName, isNull);
      expect(profile.emailVerified, isNull);
    });

    test('a body without a username is a failure, not a profile', () async {
      final adapter = FakeAdapter((_) async => jsonBody(200, {'id': 1}));

      expect(
        await _failureOf(_api(adapter).profile()),
        isA<ProfileUnknownFailure>(),
      );
    });

    test('PUT sends trimmed names and a phone without separators', () async {
      final adapter = FakeAdapter((_) async => jsonBody(200, userJson()));

      await _api(adapter).updateProfile(
        const ProfileUpdate(
          firstName: ' Jordan ',
          lastName: 'Rivers-Hale',
          phone: '+90 555 987-65 43',
        ),
      );

      final request = adapter.requests.single;
      expect(request.method, 'PUT');
      expect(request.path, '/api/v1/users/me/profile');
      expect(request.data, {
        'firstName': 'Jordan',
        'lastName': 'Rivers-Hale',
        'phone': '+905559876543',
      });
    });

    test('PUT omits empty fields so they are cleared', () async {
      final adapter = FakeAdapter((_) async => jsonBody(200, userJson()));

      await _api(adapter).updateProfile(
        const ProfileUpdate(firstName: 'Jordan', lastName: '  ', phone: ''),
      );

      expect(adapter.requests.single.data, {'firstName': 'Jordan'});
    });

    test('a 400 with field errors maps to a validation failure', () async {
      final adapter = FakeAdapter(
        (_) async => _problem(
          400,
          'VALIDATION_FAILED',
          'Validation failed',
          errors: [
            {'field': 'phone', 'message': 'must match the expected pattern'},
          ],
        ),
      );

      final failure = await _failureOf(
        _api(adapter).updateProfile(const ProfileUpdate()),
      );

      expect(failure, isA<ProfileValidationFailure>());
      final validation = failure as ProfileValidationFailure;
      expect(validation.message, 'Validation failed');
      expect(validation.fieldErrors, {
        'phone': 'must match the expected pattern',
      });
    });

    test('a 500 and a lost connection map to unknown and network', () async {
      final server = FakeAdapter(
        (_) async => _problem(500, 'INTERNAL_SERVER_ERROR', 'Boom'),
      );
      final lost = FakeAdapter(
        (o) async => throw DioException(
          requestOptions: o,
          type: DioExceptionType.connectionError,
        ),
      );

      final unknown = await _failureOf(_api(server).profile());
      expect(unknown, isA<ProfileUnknownFailure>());
      expect((unknown as ProfileUnknownFailure).statusCode, 500);
      expect(
        await _failureOf(_api(lost).profile()),
        isA<ProfileNetworkFailure>(),
      );
    });
  });

  group('PRF-02 password', () {
    test('POST sends exactly the current and new password', () async {
      final adapter = FakeAdapter(
        (_) async =>
            jsonBody(200, {'message': 'Password changed successfully'}),
      );

      await _api(adapter)
          .changePassword(current: 'old-secret-1', next: 'new-secret-22');

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/api/v1/users/me/password');
      expect(request.data, {
        'currentPassword': 'old-secret-1',
        'newPassword': 'new-secret-22',
      });
    });

    test('D-28 the confirm field is never part of the request', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, {'message': 'ok'}),
      );

      await _api(adapter)
          .changePassword(current: 'a-secret-1', next: 'b-secret-2');

      final data = adapter.requests.single.data as Map<Object?, Object?>;
      expect(data.keys, unorderedEquals(['currentPassword', 'newPassword']));
    });

    test('INVALID_PASSWORD for the current password is recognised', () async {
      final adapter = FakeAdapter(
        (_) async =>
            _problem(400, 'INVALID_PASSWORD', 'Current password is incorrect'),
      );

      expect(
        await _failureOf(_api(adapter).changePassword(current: 'x', next: 'y')),
        isA<PasswordIncorrectFailure>(),
      );
    });

    test(
      'INVALID_PASSWORD for the same password keeps the API message',
      () async {
        final adapter = FakeAdapter(
          (_) async => _problem(
            400,
            'INVALID_PASSWORD',
            'New password must be different from current password',
          ),
        );

        final failure = await _failureOf(
          _api(adapter).changePassword(current: 'x', next: 'x'),
        );

        expect(failure, isA<PasswordRejectedFailure>());
        expect(
          (failure as PasswordRejectedFailure).message,
          'New password must be different from current password',
        );
      },
    );

    test('a 502 is unknown and a timeout is network', () async {
      final gateway = FakeAdapter((_) async => jsonBody(502, null));
      final slow = FakeAdapter(
        (o) async => throw DioException(
          requestOptions: o,
          type: DioExceptionType.receiveTimeout,
        ),
      );

      expect(
        await _failureOf(_api(gateway).changePassword(current: 'x', next: 'y')),
        isA<ProfileUnknownFailure>(),
      );
      expect(
        await _failureOf(_api(slow).changePassword(current: 'x', next: 'y')),
        isA<ProfileNetworkFailure>(),
      );
    });
  });

  group('PRF-03 avatar', () {
    test('POST sends the picture as the multipart field avatar', () async {
      final adapter = FakeAdapter(
        (_) async => jsonBody(200, {
          'avatarUrl': '/api/v1/files/avatars/new.png',
          'message': 'Avatar uploaded successfully',
        }),
      );

      final url = await _api(adapter).uploadAvatar(
        AvatarFile(
          name: 'me.png',
          mimeType: 'image/png',
          bytes: Uint8List.fromList([1, 2, 3]),
        ),
      );

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/api/v1/users/me/avatar');
      final form = request.data as FormData;
      expect(form.files.single.key, 'avatar');
      expect(form.files.single.value.filename, 'me.png');
      expect(form.files.single.value.contentType.toString(), 'image/png');
      expect(form.files.single.value.length, 3);
      expect(url, '/api/v1/files/avatars/new.png');
    });

    test('DELETE removes the avatar', () async {
      final adapter = FakeAdapter(
        (_) async =>
            jsonBody(200, {'avatarUrl': null, 'message': 'Avatar deleted'}),
      );

      await _api(adapter).removeAvatar();

      expect(adapter.requests.single.method, 'DELETE');
      expect(adapter.requests.single.path, '/api/v1/users/me/avatar');
    });

    test('FILE_UPLOAD_ERROR and 413 keep the API message', () async {
      final bad = FakeAdapter(
        (_) async => _problem(
          400,
          'FILE_UPLOAD_ERROR',
          'File size exceeds maximum limit of 5MB',
        ),
      );
      final large = FakeAdapter(
        (_) async => _problem(
          413,
          'PAYLOAD_TOO_LARGE',
          'The uploaded file or request is too large.',
        ),
      );
      final file = AvatarFile(
        name: 'me.png',
        mimeType: 'image/png',
        bytes: Uint8List(1),
      );

      final first = await _failureOf(_api(bad).uploadAvatar(file));
      final second = await _failureOf(_api(large).uploadAvatar(file));

      expect(
        (first as AvatarRejectedFailure).message,
        'File size exceeds maximum limit of 5MB',
      );
      expect(second, isA<AvatarRejectedFailure>());
    });

    test('a socket failure while uploading is a network failure', () async {
      final adapter = FakeAdapter(
        (o) async => throw DioException(
          requestOptions: o,
          type: DioExceptionType.unknown,
          error: const SocketException('down'),
        ),
      );

      expect(
        await _failureOf(
          _api(adapter).uploadAvatar(
            AvatarFile(
              name: 'a.png',
              mimeType: 'image/png',
              bytes: Uint8List(1),
            ),
          ),
        ),
        isA<ProfileNetworkFailure>(),
      );
    });
  });
}
