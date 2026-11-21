import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_repository.dart';

class FakeDamageRepository implements DamageRepository {
  Future<List<DamageReport>> Function()? onMine;
  Future<DamageReport> Function(int id)? onDamage;
  Future<void> Function(int id, String reason, String? comments)? onDispute;

  final List<(int, String, String?)> disputes = [];
  int mineCalls = 0;
  int damageCalls = 0;

  @override
  Future<List<DamageReport>> myDamages() {
    mineCalls++;
    final handler = onMine;
    return handler == null ? Future.value(const []) : handler();
  }

  @override
  Future<DamageReport> damage(int id) {
    damageCalls++;
    final handler = onDamage;
    if (handler == null) throw StateError('no damage handler');
    return handler(id);
  }

  @override
  Future<void> dispute(int id, {required String reason, String? comments}) {
    disputes.add((id, reason, comments));
    final handler = onDispute;
    return handler == null ? Future.value() : handler(id, reason, comments);
  }
}
