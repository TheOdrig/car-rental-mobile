import 'package:car_rental_mobile/src/features/damages/domain/damage_failure.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';

Map<String, dynamic> asJsonMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  throw const DamageUnknownFailure();
}

DamageReport parseDamage(Object? value) {
  final map = asJsonMap(value);
  final status = _status(_string(map['status']));
  final category = _category(_string(map['category']));
  final reportedAt = _instant(map['reportedAt']);
  final description = _string(map['description']);
  if (status == null ||
      category == null ||
      reportedAt == null ||
      description == null) {
    throw const DamageUnknownFailure();
  }
  final photos = map['photos'];
  return DamageReport(
    id: _int(map['id']),
    rentalId: _int(map['rentalId']),
    carId: _int(map['carId']),
    carLicensePlate: _string(map['carLicensePlate']) ?? '',
    car: _car(map['carSummary']),
    description: description,
    category: category,
    severity: _severity(_string(map['severity'])),
    status: status,
    damageLocation: _string(map['damageLocation']),
    reportedAt: reportedAt,
    currency: _string(map['currency']),
    repairCostEstimate: _double(map['repairCostEstimate']),
    customerLiability: _double(map['customerLiability']),
    insuranceCoverage: map['insuranceCoverage'] is bool
        ? map['insuranceCoverage'] as bool
        : null,
    assessedAt: _instant(map['assessedAt']),
    originalLiability: _double(map['originalLiability']),
    refundAmount: _double(map['refundAmount']),
    disputeReason: _string(map['disputeReason']),
    disputeComments: _string(map['disputeComments']),
    disputedAt: _instant(map['disputedAt']),
    resolutionNotes: _string(map['resolutionNotes']),
    resolvedAt: _instant(map['resolvedAt']),
    photos: photos is List<dynamic>
        ? [
            for (final item in photos)
              if (_photo(item) case final DamagePhoto photo) photo,
          ]
        : const [],
  );
}

DamageCar? _car(Object? value) {
  if (value is! Map<String, dynamic>) return null;
  return DamageCar(
    brand: _string(value['brand']),
    model: _string(value['model']),
    licensePlate: _string(value['licensePlate']),
  );
}

DamagePhoto? _photo(Object? value) {
  if (value is! Map<String, dynamic>) return null;
  final id = value['id'];
  final url = _string(value['secureUrl']);
  if (id is! num || url == null) return null;
  final size = value['fileSize'];
  return DamagePhoto(
    id: id.toInt(),
    fileName: _string(value['fileName']) ?? 'photo',
    url: url,
    fileSize: size is num ? size.toInt() : null,
    uploadedAt: _instant(value['uploadedAt']),
  );
}

DamageStatus? _status(String? value) => switch (value) {
  'REPORTED' => DamageStatus.reported,
  'UNDER_ASSESSMENT' => DamageStatus.underAssessment,
  'ASSESSED' => DamageStatus.assessed,
  'CHARGED' => DamageStatus.charged,
  'DISPUTED' => DamageStatus.disputed,
  'RESOLVED' => DamageStatus.resolved,
  _ => null,
};

DamageSeverity? _severity(String? value) => switch (value) {
  'MINOR' => DamageSeverity.minor,
  'MODERATE' => DamageSeverity.moderate,
  'MAJOR' => DamageSeverity.major,
  'TOTAL_LOSS' => DamageSeverity.totalLoss,
  _ => null,
};

DamageCategory? _category(String? value) => switch (value) {
  'SCRATCH' => DamageCategory.scratch,
  'DENT' => DamageCategory.dent,
  'GLASS_DAMAGE' => DamageCategory.glassDamage,
  'TIRE_DAMAGE' => DamageCategory.tireDamage,
  'INTERIOR_DAMAGE' => DamageCategory.interiorDamage,
  'MECHANICAL_DAMAGE' => DamageCategory.mechanicalDamage,
  _ => null,
};

String? _string(Object? value) {
  return value is String && value.isNotEmpty ? value : null;
}

int _int(Object? value) {
  return value is num ? value.toInt() : throw const DamageUnknownFailure();
}

double? _double(Object? value) => value is num ? value.toDouble() : null;

DateTime? _instant(Object? value) {
  return value is String ? DateTime.tryParse(value) : null;
}
