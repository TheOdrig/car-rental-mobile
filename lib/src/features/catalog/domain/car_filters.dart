import 'package:flutter/foundation.dart';

@immutable
class CarFilterOptions {
  const CarFilterOptions({
    this.brands = const [],
    this.bodyTypes = const [],
    this.transmissionTypes = const [],
    this.fuelTypes = const [],
  });

  final List<String> brands;
  final List<String> bodyTypes;
  final List<String> transmissionTypes;
  final List<String> fuelTypes;

  bool get isEmpty =>
      brands.isEmpty &&
      bodyTypes.isEmpty &&
      transmissionTypes.isEmpty &&
      fuelTypes.isEmpty;
}

enum CarFilterKey { brand, bodyType, transmissionType, fuelType }

@immutable
class CarFilterSelection {
  const CarFilterSelection({
    this.brand,
    this.bodyType,
    this.transmissionType,
    this.fuelType,
  });

  final String? brand;
  final String? bodyType;
  final String? transmissionType;
  final String? fuelType;

  String? valueOf(CarFilterKey key) => switch (key) {
    CarFilterKey.brand => brand,
    CarFilterKey.bodyType => bodyType,
    CarFilterKey.transmissionType => transmissionType,
    CarFilterKey.fuelType => fuelType,
  };

  CarFilterSelection withValue(CarFilterKey key, String? value) {
    return CarFilterSelection(
      brand: key == CarFilterKey.brand ? value : brand,
      bodyType: key == CarFilterKey.bodyType ? value : bodyType,
      transmissionType: key == CarFilterKey.transmissionType
          ? value
          : transmissionType,
      fuelType: key == CarFilterKey.fuelType ? value : fuelType,
    );
  }

  List<MapEntry<CarFilterKey, String>> get active => [
    for (final key in CarFilterKey.values)
      if (valueOf(key) case final value? when value.isNotEmpty)
        MapEntry(key, value),
  ];

  bool get isActive => active.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is CarFilterSelection &&
      other.brand == brand &&
      other.bodyType == bodyType &&
      other.transmissionType == transmissionType &&
      other.fuelType == fuelType;

  @override
  int get hashCode => Object.hash(brand, bodyType, transmissionType, fuelType);
}
