import 'package:flutter/foundation.dart';

@immutable
class CarSummary {
  const CarSummary({
    required this.id,
    required this.brand,
    required this.model,
    required this.productionYear,
    required this.price,
    required this.currency,
    this.fuelType,
    this.transmissionType,
    this.seats,
    this.imageUrl,
    this.thumbnailUrl,
  });

  final int id;
  final String brand;
  final String model;
  final int productionYear;
  final double price;
  final String currency;
  final String? fuelType;
  final String? transmissionType;
  final int? seats;
  final String? imageUrl;
  final String? thumbnailUrl;

  String get name => '$brand $model';
}
