import 'package:car_rental_mobile/src/features/catalog/domain/car_status.dart';
import 'package:flutter/foundation.dart';

@immutable
class CarDetail {
  const CarDetail({
    required this.id,
    required this.brand,
    required this.model,
    required this.productionYear,
    required this.price,
    required this.currency,
    required this.status,
    this.fuelType,
    this.transmissionType,
    this.seats,
    this.kilometer,
    this.color,
    this.notes,
    this.imageUrl,
  });

  final int id;
  final String brand;
  final String model;
  final int productionYear;
  final double price;
  final String currency;
  final CarStatus status;
  final String? fuelType;
  final String? transmissionType;
  final int? seats;
  final int? kilometer;
  final String? color;
  final String? notes;
  final String? imageUrl;

  String get name => '$brand $model';

  bool get isAvailable => status == CarStatus.available;
}
