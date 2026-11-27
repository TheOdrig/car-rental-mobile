import 'package:car_rental_mobile/src/features/catalog/domain/similar_car.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_copy.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_widgets.dart';
import 'package:car_rental_mobile/src/shared/presentation/car_image.dart';
import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

class SimilarCarsSection extends StatelessWidget {
  const SimilarCarsSection({
    required this.cars,
    required this.onOpenCar,
    super.key,
  });

  final List<SimilarCar> cars;
  final ValueChanged<int> onOpenCar;

  @override
  Widget build(BuildContext context) {
    if (cars.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      label: CatalogCopy.similarSection,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              CatalogCopy.similarTitle,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < cars.length; i++) ...[
                    if (i > 0) const SizedBox(width: 12),
                    SizedBox(
                      width: 200,
                      child: _SimilarCarCard(
                        car: cars[i],
                        onTap: () => onOpenCar(cars[i].id),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SimilarCarCard extends StatelessWidget {
  const _SimilarCarCard({required this.car, required this.onTap});

  final SimilarCar car;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    final reason = car.similarityReasons.isEmpty
        ? null
        : car.similarityReasons.first;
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
            Stack(
              children: [
                CarImage(
                  url: car.imageUrl,
                  label: CatalogCopy.similarImageAlt(
                    car.brand,
                    car.model,
                    car.productionYear,
                  ),
                ),
                if (reason != null)
                  Positioned(
                    top: 8,
                    left: 8,
                    right: 8,
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          reason,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    car.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    car.bodyType == null
                        ? '${car.productionYear}'
                        : '${car.productionYear} • ${car.bodyType}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  PriceText(amount: car.dailyRate, currency: car.currency),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
