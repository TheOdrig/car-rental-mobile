import 'package:car_rental_mobile/src/features/auth/domain/registration_data.dart';
import 'package:car_rental_mobile/src/features/auth/domain/user_profile.dart';

abstract interface class AuthRepository {
  Future<UserProfile?> restore();

  Future<UserProfile> login({
    required String username,
    required String password,
  });

  Future<UserProfile> register(RegistrationData data);

  Future<void> forgotPassword(String email);

  Future<void> logout();
}
