import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_copy.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_widgets.dart';
import 'package:flutter/material.dart';

enum FilterOptionsStatus { loading, ready, failure }

@immutable
class CarFiltersViewState {
  const CarFiltersViewState({
    this.optionsStatus = FilterOptionsStatus.ready,
    this.options = const CarFilterOptions(),
    this.selection = const CarFilterSelection(),
  });

  final FilterOptionsStatus optionsStatus;
  final CarFilterOptions options;
  final CarFilterSelection selection;
}

class CarFiltersSheet extends StatelessWidget {
  const CarFiltersSheet({
    required this.state,
    required this.onSelectionChanged,
    required this.onReset,
    required this.onApply,
    super.key,
  });

  final CarFiltersViewState state;
  final ValueChanged<CarFilterSelection> onSelectionChanged;
  final VoidCallback onReset;
  final VoidCallback onApply;

  void _toggle(CarFilterKey key, String value) {
    final current = state.selection.valueOf(key);
    onSelectionChanged(
      state.selection.withValue(key, current == value ? null : value),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final options = state.options;
    return Material(
      color: scheme.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      CatalogCopy.filtersTitle,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (state.selection.isActive)
                    TextButton.icon(
                      onPressed: onReset,
                      icon: const Icon(Icons.restart_alt, size: 18),
                      label: const Text(CatalogCopy.resetAll),
                      style: TextButton.styleFrom(
                        foregroundColor: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Section(
                      title: CatalogCopy.brandSection,
                      values: options.brands,
                      selected: state.selection.brand,
                      status: state.optionsStatus,
                      onToggle: (v) => _toggle(CarFilterKey.brand, v),
                    ),
                    _Section(
                      title: CatalogCopy.bodyTypeSection,
                      values: options.bodyTypes,
                      selected: state.selection.bodyType,
                      status: state.optionsStatus,
                      onToggle: (v) => _toggle(CarFilterKey.bodyType, v),
                    ),
                    _Section(
                      title: CatalogCopy.transmissionSection,
                      values: options.transmissionTypes,
                      selected: state.selection.transmissionType,
                      status: state.optionsStatus,
                      onToggle: (v) =>
                          _toggle(CarFilterKey.transmissionType, v),
                    ),
                    _Section(
                      title: CatalogCopy.fuelTypeSection,
                      values: options.fuelTypes,
                      selected: state.selection.fuelType,
                      status: state.optionsStatus,
                      onToggle: (v) => _toggle(CarFilterKey.fuelType, v),
                    ),
                  ],
                ),
              ),
            ),
            Divider(height: 1, color: scheme.outline),
            Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton(
                onPressed: onApply,
                child: const Text(CatalogCopy.applyFilters),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.values,
    required this.selected,
    required this.status,
    required this.onToggle,
  });

  final String title;
  final List<String> values;
  final String? selected;
  final FilterOptionsStatus status;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          if (status == FilterOptionsStatus.loading)
            const SkeletonBox(height: 40)
          else if (status == FilterOptionsStatus.failure)
            Text(CatalogCopy.optionsFailed, style: muted)
          else if (values.isEmpty)
            Text(CatalogCopy.optionsEmpty, style: muted)
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final value in values)
                  ChoiceChip(
                    label: Text(value),
                    selected: value == selected,
                    onSelected: (_) => onToggle(value),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
