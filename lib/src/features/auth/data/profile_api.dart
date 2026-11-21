import 'package:car_rental_mobile/src/features/auth/data/auth_failure_mapper.dart';
import 'package:car_rental_mobile/src/features/auth/domain/auth_failure.dart';
import 'package:car_rental_mobile/src/features/auth/domain/user_profile.dart';
import 'package:dio/dio.dart';

class ProfileApi {
  ProfileApi({required this._dio});

  final Dio _dio;

  Future<UserProfile> fetch() async {
    final Response<dynamic> response;
    try {
      response = await _dio.get<dynamic>('/api/v1/users/me/profile');
    } on DioException catch (error) {
      throw mapDioException(error);
    }
    final data = response.data;
    if (data is! Map<String, dynamic>) throw const UnknownFailure();
    final username = data['username'];
    if (username is! String) throw const UnknownFailure();
    final id = data['id'];
    return UserProfile(
      id: id is num ? id.toInt() : null,
      username: username,
      email: _string(data['email']),
      firstName: _string(data['firstName']),
      lastName: _string(data['lastName']),
      phone: _string(data['phone']),
      emailVerified: data['emailVerified'] == true,
    );
  }

  static String? _string(Object? value) => value is String ? value : null;
}
