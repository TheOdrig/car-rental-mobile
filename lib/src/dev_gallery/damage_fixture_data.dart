import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';

const _corolla = DamageCar(
  brand: 'Toyota',
  model: 'Corolla',
  licensePlate: '34 ABC 101',
);

DamagePhoto _photo(int id, String name, {String? marker}) => DamagePhoto(
  id: id,
  fileName: name,
  url:
      '/api/v1/files/damage-photos/'
      '${marker == null ? '' : '$marker-'}dmg-$id.jpg',
  fileSize: 412000 + id,
  uploadedAt: DateTime(2027, 3, 2, 16, 20),
);

final damageCharged = DamageReport(
  id: 2201,
  rentalId: 1041,
  carId: 101,
  carLicensePlate: '34 ABC 101',
  car: _corolla,
  description: 'Deep scratch along the front bumper, about 30 cm long.',
  category: DamageCategory.scratch,
  severity: DamageSeverity.moderate,
  status: DamageStatus.charged,
  damageLocation: 'Front bumper',
  reportedAt: DateTime(2027, 3, 2, 16, 10),
  currency: 'USD',
  repairCostEstimate: 420,
  customerLiability: 280,
  insuranceCoverage: true,
  assessedAt: DateTime(2027, 3, 4, 10, 5),
  photos: [
    _photo(9001, 'front-bumper-1.jpg'),
    _photo(9002, 'front-bumper-2.jpg'),
    _photo(9003, 'wide-shot.jpg'),
  ],
);

final damageReported = DamageReport(
  id: 2202,
  rentalId: 1037,
  carId: 102,
  carLicensePlate: '06 BMW 320',
  car: const DamageCar(brand: 'BMW', model: '320i', licensePlate: '06 BMW 320'),
  description: 'Dent on the rear left door found at return.',
  category: DamageCategory.dent,
  status: DamageStatus.reported,
  reportedAt: DateTime(2027, 3, 8, 9, 40),
);

final damageUnderAssessment = DamageReport(
  id: 2206,
  rentalId: 1009,
  carId: 107,
  carLicensePlate: '34 MBZ 107',
  car: const DamageCar(
    brand: 'Mercedes',
    model: 'GLC 300 4MATIC Coupe',
    licensePlate: '34 MBZ 107',
  ),
  description: 'Warning light on after return; the garage is checking it.',
  category: DamageCategory.mechanicalDamage,
  status: DamageStatus.underAssessment,
  reportedAt: DateTime(2027, 3, 6, 11, 15),
);

final damageAssessed = DamageReport(
  id: 2203,
  rentalId: 1029,
  carId: 103,
  carLicensePlate: '35 TSL 003',
  car: const DamageCar(
    brand: 'Tesla',
    model: 'Model 3',
    licensePlate: '35 TSL 003',
  ),
  description: 'Small chip in the windshield, lower right corner.',
  category: DamageCategory.glassDamage,
  severity: DamageSeverity.minor,
  status: DamageStatus.assessed,
  damageLocation: 'Windshield',
  reportedAt: DateTime(2027, 2, 24, 13, 30),
  currency: 'USD',
  repairCostEstimate: 180,
  customerLiability: 180,
  insuranceCoverage: false,
  assessedAt: DateTime(2027, 2, 26, 9, 0),
);

final damageDisputed = DamageReport(
  id: 2204,
  rentalId: 1018,
  carId: 104,
  carLicensePlate: '16 VWG 104',
  car: const DamageCar(
    brand: 'Volkswagen',
    model: 'Golf',
    licensePlate: '16 VWG 104',
  ),
  description: 'Rear right tire sidewall cut, replaced at our garage.',
  category: DamageCategory.tireDamage,
  severity: DamageSeverity.major,
  status: DamageStatus.disputed,
  damageLocation: 'Rear right wheel',
  reportedAt: DateTime(2027, 2, 12, 15, 45),
  currency: 'USD',
  repairCostEstimate: 640,
  customerLiability: 640,
  insuranceCoverage: false,
  assessedAt: DateTime(2027, 2, 14, 10, 30),
  originalLiability: 640,
  disputeReason: 'The tire was already worn when I picked the car up.',
  disputeComments:
      'The pickup photos show the same sidewall. I can send mine if needed.',
  disputedAt: DateTime(2027, 2, 18, 19, 5),
  photos: [_photo(9101, 'tire-sidewall.jpg')],
);

final damageResolved = DamageReport(
  id: 2205,
  rentalId: 1002,
  carId: 105,
  carLicensePlate: '07 HND 105',
  car: const DamageCar(
    brand: 'Honda',
    model: 'CR-V',
    licensePlate: '07 HND 105',
  ),
  description: 'Coffee stain on the rear seat upholstery.',
  category: DamageCategory.interiorDamage,
  severity: DamageSeverity.moderate,
  status: DamageStatus.resolved,
  damageLocation: 'Rear seat',
  reportedAt: DateTime(2027, 1, 20, 12, 0),
  currency: 'EUR',
  repairCostEstimate: 300,
  customerLiability: 120,
  insuranceCoverage: false,
  assessedAt: DateTime(2027, 1, 22, 9, 30),
  originalLiability: 300,
  refundAmount: 180,
  disputeReason: 'The stain was there at pickup.',
  disputedAt: DateTime(2027, 1, 25, 18, 20),
  resolutionNotes: 'After checking the pickup photos we reduced the charge.',
  resolvedAt: DateTime(2027, 1, 29, 14, 10),
);

final damageListFixture = <DamageReport>[
  damageCharged,
  damageReported,
  damageUnderAssessment,
  damageAssessed,
  damageDisputed,
  damageResolved,
];

DamageReport damageWithPhotos(String marker) => DamageReport(
  id: damageCharged.id,
  rentalId: damageCharged.rentalId,
  carId: damageCharged.carId,
  carLicensePlate: damageCharged.carLicensePlate,
  car: damageCharged.car,
  description: damageCharged.description,
  category: damageCharged.category,
  severity: damageCharged.severity,
  status: damageCharged.status,
  damageLocation: damageCharged.damageLocation,
  reportedAt: damageCharged.reportedAt,
  currency: damageCharged.currency,
  repairCostEstimate: damageCharged.repairCostEstimate,
  customerLiability: damageCharged.customerLiability,
  insuranceCoverage: damageCharged.insuranceCoverage,
  assessedAt: damageCharged.assessedAt,
  photos: [
    _photo(9001, 'front-bumper-1.jpg', marker: marker),
    _photo(9002, 'front-bumper-2.jpg'),
    _photo(9003, 'wide-shot.jpg', marker: marker),
  ],
);
