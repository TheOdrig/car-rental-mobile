import 'package:car_rental_mobile/src/dev_gallery/damage_fixture_data.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_rules.dart';
import 'package:flutter_test/flutter_test.dart';

DamageReport _damage({
  String? reason,
  String? comments,
  DateTime? disputedAt,
  String? notes,
  DateTime? resolvedAt,
  double? refund,
}) {
  return DamageReport(
    id: 1,
    rentalId: 2,
    carId: 3,
    carLicensePlate: '35 XYZ 999',
    description: 'Scuff',
    category: DamageCategory.scratch,
    status: DamageStatus.charged,
    reportedAt: DateTime(2027, 3, 1),
    disputeReason: reason,
    disputeComments: comments,
    disputedAt: disputedAt,
    resolutionNotes: notes,
    resolvedAt: resolvedAt,
    refundAmount: refund,
  );
}

void main() {
  group('DMG-02 canDisputeDamage', () {
    test('only CHARGED can be disputed, as in the API and the web', () {
      for (final status in DamageStatus.values) {
        expect(
          canDisputeDamage(status),
          status == DamageStatus.charged,
          reason: status.name,
        );
      }
    });
  });

  group('DMG-01 hasDisputeActivity', () {
    test('a plain damage has none', () {
      expect(hasDisputeActivity(_damage()), isFalse);
      expect(hasDisputeActivity(_damage(reason: '', notes: '')), isFalse);
    });

    test('any dispute field counts, a zero refund too', () {
      expect(hasDisputeActivity(_damage(reason: 'Worn')), isTrue);
      expect(hasDisputeActivity(_damage(comments: 'See photos')), isTrue);
      expect(hasDisputeActivity(_damage(disputedAt: DateTime(2027))), isTrue);
      expect(hasDisputeActivity(_damage(notes: 'Reviewed')), isTrue);
      expect(hasDisputeActivity(_damage(resolvedAt: DateTime(2027))), isTrue);
      expect(hasDisputeActivity(_damage(refund: 0)), isTrue);
    });

    test('the fixtures agree with the statuses', () {
      expect(hasDisputeActivity(damageCharged), isFalse);
      expect(hasDisputeActivity(damageReported), isFalse);
      expect(hasDisputeActivity(damageAssessed), isFalse);
      expect(hasDisputeActivity(damageDisputed), isTrue);
      expect(hasDisputeActivity(damageResolved), isTrue);
    });
  });
}
