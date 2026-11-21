import 'package:flutter/foundation.dart';

@immutable
class SimilarCar {
  const SimilarCar({
    required this.id,
    required this.brand,
    required this.model,
    required this.productionYear,
    required this.dailyRate,
    required this.totalPrice,
    required this.currency,
    this.bodyType,
    this.imageUrl,
    this.similarityReasons = const [],
  });

  final int id;
  final String brand;
  final String model;
  final int productionYear;
  final double dailyRate;
  final double totalPrice;
  final String currency;
  final String? bodyType;
  final String? imageUrl;
  final List<String> similarityReasons;

  String get name => '$brand $model';
}
