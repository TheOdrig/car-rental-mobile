import 'package:flutter/foundation.dart';

@immutable
class PriceModifier {
  const PriceModifier({
    required this.strategyName,
    required this.description,
    required this.multiplier,
    required this.isDiscount,
    required this.formattedPercentage,
  });

  final String strategyName;
  final String description;
  final double multiplier;
  final bool isDiscount;
  final String formattedPercentage;
}

@immutable
class PricePreview {
  const PricePreview({
    required this.basePrice,
    required this.baseTotalPrice,
    required this.finalPrice,
    required this.effectiveDailyPrice,
    required this.totalSavings,
    required this.combinedMultiplier,
    required this.rentalDays,
    this.appliedModifiers = const [],
  });

  final double basePrice;
  final double baseTotalPrice;
  final double finalPrice;
  final double effectiveDailyPrice;
  final double totalSavings;
  final double combinedMultiplier;
  final int rentalDays;
  final List<PriceModifier> appliedModifiers;
}
