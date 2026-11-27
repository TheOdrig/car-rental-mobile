import 'package:car_rental_mobile/src/features/catalog/domain/car_detail.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/price_preview.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_copy.dart';
import 'package:car_rental_mobile/src/shared/format.dart';
import 'package:car_rental_mobile/src/shared/presentation/skeleton.dart';
import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

enum PricePhase { none, loading, ready, failed }

class BookingCard extends StatelessWidget {
  const BookingCard({
    required this.car,
    required this.signedIn,
    required this.pricePhase,
    required this.onPickStart,
    required this.onPickEnd,
    required this.onLogin,
    required this.onRequestRental,
    this.startDate,
    this.endDate,
    this.startError,
    this.endError,
    this.rangeError,
    this.price,
    super.key,
  });

  final CarDetail car;
  final bool signedIn;
  final PricePhase pricePhase;
  final VoidCallback onPickStart;
  final VoidCallback onPickEnd;
  final VoidCallback onLogin;
  final VoidCallback onRequestRental;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? startError;
  final String? endError;
  final String? rangeError;
  final PricePreview? price;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (!car.isAvailable) {
      return Text(
        CatalogCopy.statusMessage(car.status),
        textAlign: TextAlign.center,
        style: TextStyle(color: scheme.onSurfaceVariant),
      );
    }
    final showPrice = pricePhase != PricePhase.none && rangeError == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DateField(
          label: CatalogCopy.startDate,
          value: startDate,
          error: startError,
          onTap: onPickStart,
        ),
        const SizedBox(height: 12),
        _DateField(
          label: CatalogCopy.endDate,
          value: endDate,
          error: endError,
          onTap: onPickEnd,
        ),
        const SizedBox(height: 8),
        Text(
          CatalogProposedCopy.maxDaysHint,
          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
        ),
        if (showPrice) ...[
          const SizedBox(height: 16),
          PricePreviewView(
            phase: pricePhase,
            preview: price,
            currency: car.currency,
          ),
        ],
        if (rangeError != null) ...[
          const SizedBox(height: 12),
          Text(rangeError!, style: TextStyle(color: scheme.error)),
        ],
        const SizedBox(height: 16),
        if (signedIn) ...[
          FilledButton(
            onPressed: onRequestRental,
            child: const Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(CatalogCopy.requestRental),
                Icon(Icons.arrow_forward, size: 18),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            CatalogCopy.requestNote,
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
          ),
        ] else ...[
          Text(
            CatalogCopy.loginToBookPrompt,
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onLogin,
            child: const Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Icon(Icons.login, size: 18),
                Text(CatalogCopy.loginToBook),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.error,
    required this.onTap,
  });

  final String label;
  final DateTime? value;
  final String? error;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          button: true,
          label: label,
          value: value == null ? CatalogCopy.selectDate : formatDate(value!),
          excludeSemantics: true,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(tokens.radiusMd),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                border: Border.all(
                  color: error == null ? scheme.outline : scheme.error,
                ),
                borderRadius: BorderRadius.circular(tokens.radiusMd),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: scheme.onSurface,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      value == null
                          ? CatalogCopy.selectDate
                          : formatDate(value!),
                      style: TextStyle(
                        color: value == null
                            ? scheme.onSurfaceVariant
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 4),
          Text(error!, style: TextStyle(color: scheme.error, fontSize: 12)),
        ],
      ],
    );
  }
}

class PricePreviewView extends StatelessWidget {
  const PricePreviewView({
    required this.phase,
    required this.preview,
    required this.currency,
    super.key,
  });

  final PricePhase phase;
  final PricePreview? preview;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    final loading = phase == PricePhase.loading;
    final data = preview;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
        border: Border.all(color: scheme.outline),
        borderRadius: BorderRadius.circular(tokens.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (loading)
            const _PriceSkeleton()
          else if (data != null) ...[
            _Line(
              label: CatalogCopy.rentalLine(data.rentalDays),
              value: formatMoney(data.baseTotalPrice, currency),
              color: scheme.onSurfaceVariant,
            ),
            if (data.appliedModifiers.isNotEmpty) ...[
              const Divider(height: 24),
              Row(
                children: [
                  Icon(
                    Icons.auto_awesome_outlined,
                    size: 16,
                    color: tokens.successSubtleForeground,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      CatalogCopy.priceAdjustments.toUpperCase(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                        color: tokens.successSubtleForeground,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final modifier in data.appliedModifiers)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: _Line(
                    label: modifier.description,
                    value: modifier.formattedPercentage,
                    color: scheme.onSurfaceVariant,
                    valueColor: modifier.multiplier == 1
                        ? null
                        : modifier.isDiscount
                        ? tokens.successSubtleForeground
                        : tokens.warningSubtleForeground,
                  ),
                ),
            ] else
              const Divider(height: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    CatalogCopy.estimatedTotal,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (data.totalSavings > 0)
                        Wrap(
                          alignment: WrapAlignment.end,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text(
                              formatMoney(data.baseTotalPrice, currency),
                              style: TextStyle(
                                decoration: TextDecoration.lineThrough,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.successSubtle,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                CatalogCopy.save(
                                  formatMoney(data.totalSavings, currency),
                                ),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.successSubtleForeground,
                                ),
                              ),
                            ),
                          ],
                        ),
                      Text(
                        formatMoney(data.finalPrice, currency),
                        textAlign: TextAlign.end,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              phase == PricePhase.failed
                  ? CatalogCopy.chargedInFallback(currency)
                  : CatalogCopy.chargedIn(currency),
              textAlign: TextAlign.end,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.label,
    required this.value,
    required this.color,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color color;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(label, style: TextStyle(color: color)),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: valueColor ?? color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _PriceSkeleton extends StatelessWidget {
  const _PriceSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkeletonBox(width: 160),
        SizedBox(height: 12),
        SkeletonBox(width: 120, height: 12),
        SizedBox(height: 16),
        SkeletonBox(width: 96, height: 32),
      ],
    );
  }
}
