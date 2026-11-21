import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';

abstract interface class DamageRepository {
  Future<List<DamageReport>> myDamages();

  Future<DamageReport> damage(int id);

  Future<void> dispute(int id, {required String reason, String? comments});
}
