import 'package:flutter/foundation.dart';

enum DamageStatus {
  reported,
  underAssessment,
  assessed,
  charged,
  disputed,
  resolved,
}

enum DamageSeverity { minor, moderate, major, totalLoss }

enum DamageCategory {
  scratch,
  dent,
  glassDamage,
  tireDamage,
  interiorDamage,
  mechanicalDamage,
}

@immutable
final class DamageCar {
  const DamageCar({this.brand, this.model, this.licensePlate});

  final String? brand;
  final String? model;
  final String? licensePlate;
}

@immutable
final class DamagePhoto {
  const DamagePhoto({
    required this.id,
    required this.fileName,
    required this.url,
    this.fileSize,
    this.uploadedAt,
  });

  final int id;
  final String fileName;
  final String url;
  final int? fileSize;
  final DateTime? uploadedAt;
}

@immutable
final class DamageReport {
  const DamageReport({
    required this.id,
    required this.rentalId,
    required this.carId,
    required this.carLicensePlate,
    required this.description,
    required this.category,
    required this.status,
    required this.reportedAt,
    this.car,
    this.severity,
    this.damageLocation,
    this.currency,
    this.repairCostEstimate,
    this.customerLiability,
    this.insuranceCoverage,
    this.assessedAt,
    this.originalLiability,
    this.refundAmount,
    this.disputeReason,
    this.disputeComments,
    this.disputedAt,
    this.resolutionNotes,
    this.resolvedAt,
    this.photos = const [],
  });

  final int id;
  final int rentalId;
  final int carId;
  final String carLicensePlate;
  final DamageCar? car;
  final String description;
  final DamageCategory category;
  final DamageSeverity? severity;
  final DamageStatus status;
  final String? damageLocation;
  final DateTime reportedAt;
  final String? currency;
  final double? repairCostEstimate;
  final double? customerLiability;
  final bool? insuranceCoverage;
  final DateTime? assessedAt;
  final double? originalLiability;
  final double? refundAmount;
  final String? disputeReason;
  final String? disputeComments;
  final DateTime? disputedAt;
  final String? resolutionNotes;
  final DateTime? resolvedAt;
  final List<DamagePhoto> photos;
}
