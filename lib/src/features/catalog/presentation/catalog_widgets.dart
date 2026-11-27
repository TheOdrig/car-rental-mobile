import 'package:car_rental_mobile/src/features/catalog/domain/car_summary.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_copy.dart';
import 'package:car_rental_mobile/src/shared/format.dart';
import 'package:car_rental_mobile/src/shared/presentation/car_image.dart';
import 'package:car_rental_mobile/src/shared/presentation/skeleton.dart';
import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

class PriceText extends StatelessWidget {
  const PriceText({
    required this.amount,
    required this.currency,
    this.style,
    this.showPerDay = true,
    super.key,
  });

  final double amount;
  final String currency;
  final TextStyle? style;
  final bool showPerDay;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 2,
      children: [
        Text(
          formatMoney(amount, currency),
          style:
              style ??
              Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
        ),
        if (showPerDay)
          Text(
            CatalogCopy.perDay,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
          ),
      ],
    );
  }
}

class CarCard extends StatelessWidget {
  const CarCard({required this.car, required this.onTap, super.key});

  final CarSummary car;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: scheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.radiusLg),
        side: BorderSide(color: scheme.outline),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CarImage(
              url: car.thumbnailUrl ?? car.imageUrl,
              label: CatalogCopy.carImageAlt(
                car.brand,
                car.model,
                car.productionYear,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    car.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${car.productionYear}',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 16,
                    runSpacing: 4,
                    children: [
                      if (car.fuelType != null)
                        _Spec(
                          icon: Icons.local_gas_station_outlined,
                          label: CatalogCopy.fuelType,
                          value: car.fuelType!,
                        ),
                      if (car.transmissionType != null)
                        _Spec(
                          icon: Icons.tune,
                          label: CatalogCopy.transmission,
                          value: car.transmissionType!,
                        ),
                      if (car.seats != null)
                        _Spec(
                          icon: Icons.people_outline,
                          label: CatalogCopy.seats,
                          value: '${car.seats}',
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  PriceText(amount: car.price, currency: car.currency),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Spec extends StatelessWidget {
  const _Spec({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(value, style: TextStyle(color: color, fontSize: 14)),
          ),
        ],
      ),
    );
  }
}

class CarCardSkeleton extends StatelessWidget {
  const CarCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = Theme.of(context).extension<AppTokens>()!;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: scheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.radiusLg),
        side: BorderSide(color: scheme.outline),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: SizedBox.expand(child: SkeletonFill()),
          ),
          Padding(
            padding: EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 200, height: 20),
                SizedBox(height: 8),
                SkeletonBox(width: 56),
                SizedBox(height: 12),
                SkeletonBox(width: 180),
                SizedBox(height: 16),
                SkeletonBox(width: 96, height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
