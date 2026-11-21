import 'package:car_rental_mobile/src/features/profile/data/profile_failure_mapper.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_failure.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_repository.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_rules.dart';
import 'package:dio/dio.dart';

const _profilePath = '/api/v1/users/me/profile';
const _passwordPath = '/api/v1/users/me/password';
const _avatarPath = '/api/v1/users/me/avatar';

class ProfileSettingsApi implements ProfileRepository {
  ProfileSettingsApi({required this._dio});

  final Dio _dio;

  @override
  Future<ProfileDetails> profile() async {
    final data = await _send(() => _dio.get<Object?>(_profilePath));
    return parseProfile(data);
  }

  @override
  Future<ProfileDetails> updateProfile(ProfileUpdate update) async {
    final firstName = update.firstName.trim();
    final lastName = update.lastName.trim();
    final phone = normalizePhoneNumber(update.phone);
    final data = await _send(
      () => _dio.put<Object?>(
        _profilePath,
        data: {
          if (firstName.isNotEmpty) 'firstName': firstName,
          if (lastName.isNotEmpty) 'lastName': lastName,
          if (phone.isNotEmpty) 'phone': phone,
        },
      ),
    );
    return parseProfile(data);
  }

  @override
  Future<void> changePassword({
    required String current,
    required String next,
  }) async {
    await _send(
      () => _dio.post<Object?>(
        _passwordPath,
        data: {'currentPassword': current, 'newPassword': next},
      ),
    );
  }

  @override
  Future<String?> uploadAvatar(AvatarFile file) async {
    final form = FormData.fromMap({
      'avatar': MultipartFile.fromBytes(
        file.bytes,
        filename: file.name,
        contentType: DioMediaType.parse(file.mimeType),
      ),
    });
    final data = await _send(() => _dio.post<Object?>(_avatarPath, data: form));
    if (data is! Map<String, dynamic>) return null;
    return _string(data['avatarUrl']);
  }

  @override
  Future<void> removeAvatar() async {
    await _send(() => _dio.delete<Object?>(_avatarPath));
  }

  Future<Object?> _send(Future<Response<Object?>> Function() call) async {
    try {
      return (await call()).data;
    } on DioException catch (error) {
      throw mapProfileException(error);
    }
  }
}

ProfileDetails parseProfile(Object? data) {
  if (data is! Map<String, dynamic>) throw const ProfileUnknownFailure();
  final username = data['username'];
  if (username is! String || username.isEmpty) {
    throw const ProfileUnknownFailure();
  }
  final id = data['id'];
  final verified = data['emailVerified'];
  return ProfileDetails(
    id: id is num ? id.toInt() : 0,
    username: username,
    email: _string(data['email']),
    firstName: _string(data['firstName']),
    lastName: _string(data['lastName']),
    phone: _string(data['phone']),
    avatarUrl: _string(data['avatarUrl']),
    emailVerified: verified is bool ? verified : null,
  );
}

String? _string(Object? value) {
  return value is String && value.trim().isNotEmpty ? value : null;
}
