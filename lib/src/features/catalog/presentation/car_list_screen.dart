import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_sort.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_summary.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_copy.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_widgets.dart';
import 'package:car_rental_mobile/src/shared/presentation/content_width.dart';
import 'package:car_rental_mobile/src/shared/presentation/refresh_area.dart';
import 'package:car_rental_mobile/src/shared/presentation/status_view.dart';
import 'package:flutter/material.dart';

enum CarListStatus { loading, ready, failure }

extension CarSortLabel on CarSort {
  String get label => switch (this) {
    CarSort.recommended => CatalogCopy.sortRecommended,
    CarSort.priceAsc => CatalogCopy.sortPriceAsc,
    CarSort.priceDesc => CatalogCopy.sortPriceDesc,
    CarSort.nameAsc => CatalogCopy.sortNameAsc,
  };
}

@immutable
class CarListViewState {
  const CarListViewState({
    this.status = CarListStatus.ready,
    this.cars = const [],
    this.total = 0,
    this.query = '',
    this.filters = const CarFilterSelection(),
    this.sort = CarSort.recommended,
    this.loadingMore = false,
    this.loadMoreFailed = false,
  });

  final CarListStatus status;
  final List<CarSummary> cars;
  final int total;
  final String query;
  final CarFilterSelection filters;
  final CarSort sort;
  final bool loadingMore;
  final bool loadMoreFailed;
}

class CarListScreen extends StatefulWidget {
  const CarListScreen({
    required this.state,
    required this.onQueryChanged,
    required this.onOpenFilters,
    required this.onRemoveFilter,
    required this.onClearFilters,
    required this.onSortChanged,
    required this.onRetry,
    required this.onOpenCar,
    this.onLoadMore,
    this.onRefresh,
    super.key,
  });

  final CarListViewState state;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onOpenFilters;
  final ValueChanged<CarFilterKey> onRemoveFilter;
  final VoidCallback onClearFilters;
  final ValueChanged<CarSort> onSortChanged;
  final VoidCallback onRetry;
  final ValueChanged<int> onOpenCar;
  final VoidCallback? onLoadMore;
  final Future<void> Function()? onRefresh;

  @override
  State<CarListScreen> createState() => _CarListScreenState();
}

class _CarListScreenState extends State<CarListScreen> {
  late final TextEditingController _query;

  @override
  void initState() {
    super.initState();
    _query = TextEditingController(text: widget.state.query);
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final theme = Theme.of(context);
    if (state.status == CarListStatus.failure) {
      final failed = ListView(
        physics: widget.onRefresh == null
            ? null
            : const AlwaysScrollableScrollPhysics(),
        padding: centeredPadding(context, top: 16, bottom: 16),
        children: [
          StateMessage(
            icon: Icons.error_outline,
            title: CatalogCopy.errorTitle,
            description: CatalogCopy.errorDescription,
            action: OutlinedButton.icon(
              onPressed: widget.onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text(CatalogCopy.tryAgain),
            ),
          ),
        ],
      );
      final retry = widget.onRefresh;
      return retry == null
          ? failed
          : RefreshArea(onRefresh: retry, child: failed);
    }
    final loading = state.status == CarListStatus.loading;
    final header = <Widget>[
      Text(
        CatalogCopy.listTitle,
        style: theme.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        loading ? CatalogCopy.listLoading : CatalogCopy.listCount(state.total),
        style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
      ),
      const SizedBox(height: 16),
      Semantics(
        label: CatalogProposedCopy.searchHint,
        textField: true,
        child: TextField(
          controller: _query,
          textInputAction: TextInputAction.search,
          onChanged: widget.onQueryChanged,
          onSubmitted: widget.onQueryChanged,
          decoration: InputDecoration(
            hintText: CatalogProposedCopy.searchHint,
            prefixIcon: const Icon(Icons.search),
          ),
        ),
      ),
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: widget.onOpenFilters,
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            const Icon(Icons.tune, size: 18),
            const Text(CatalogCopy.filtersButton),
            if (state.filters.isActive) const _ActiveBadge(),
          ],
        ),
      ),
      if (state.filters.isActive) ...[
        const SizedBox(height: 12),
        _ActiveFilters(
          filters: state.filters,
          onRemove: widget.onRemoveFilter,
          onClear: widget.onClearFilters,
        ),
      ],
      const SizedBox(height: 12),
      if (!loading)
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 4,
          children: [
            Text(
              CatalogCopy.showing(state.cars.length, state.total),
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
            _SortMenu(value: state.sort, onChanged: widget.onSortChanged),
          ],
        ),
      const SizedBox(height: 12),
    ];
    final footer = <Widget>[
      if (!loading && state.loadingMore)
        const Padding(
          padding: EdgeInsets.only(top: 16),
          child: Center(child: CircularProgressIndicator()),
        ),
      if (!loading && state.loadMoreFailed && widget.onLoadMore != null)
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Center(
            child: OutlinedButton.icon(
              onPressed: widget.onLoadMore,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text(CatalogCopy.tryAgain),
            ),
          ),
        ),
    ];
    final insets = centeredPadding(context, top: 16, bottom: 24);
    final horizontal = EdgeInsets.symmetric(horizontal: insets.left);
    final list = CustomScrollView(
      physics: widget.onRefresh == null
          ? null
          : const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(insets.left, 16, insets.right, 0),
          sliver: SliverList(delegate: SliverChildListDelegate(header)),
        ),
        if (loading)
          SliverPadding(
            padding: horizontal,
            sliver: SliverList.separated(
              itemCount: 3,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) => const CarCardSkeleton(),
            ),
          )
        else if (state.cars.isEmpty)
          SliverPadding(
            padding: horizontal,
            sliver: const SliverToBoxAdapter(
              child: StateMessage(
                icon: Icons.grid_view_outlined,
                title: CatalogCopy.emptyTitle,
                description: CatalogCopy.emptyDescription,
              ),
            ),
          )
        else
          SliverPadding(
            padding: horizontal,
            sliver: SliverList.separated(
              itemCount: state.cars.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) => CarCard(
                car: state.cars[index],
                onTap: () => widget.onOpenCar(state.cars[index].id),
              ),
            ),
          ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(insets.left, 0, insets.right, 24),
          sliver: SliverList(delegate: SliverChildListDelegate(footer)),
        ),
      ],
    );
    final onLoadMore = widget.onLoadMore;
    final onRefresh = widget.onRefresh;
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (onLoadMore != null &&
            !loading &&
            !state.loadMoreFailed &&
            notification.metrics.extentAfter < 600) {
          onLoadMore();
        }
        return false;
      },
      child: onRefresh == null
          ? list
          : RefreshArea(onRefresh: onRefresh, child: list),
    );
  }
}

class _ActiveBadge extends StatelessWidget {
  const _ActiveBadge();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        CatalogCopy.filtersActive,
        style: TextStyle(color: scheme.onPrimary, fontSize: 12),
      ),
    );
  }
}

class _ActiveFilters extends StatelessWidget {
  const _ActiveFilters({
    required this.filters,
    required this.onRemove,
    required this.onClear,
  });

  final CarFilterSelection filters;
  final ValueChanged<CarFilterKey> onRemove;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final active = filters.active;
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final entry in active)
          InputChip(
            label: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${CatalogCopy.filterChipLabel(entry.key)}: ',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  TextSpan(
                    text: entry.value,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            deleteButtonTooltipMessage: CatalogCopy.removeFilter(entry.key),
            onDeleted: () => onRemove(entry.key),
          ),
        if (active.length > 1)
          TextButton(
            onPressed: onClear,
            child: const Text(CatalogCopy.clearAll),
          ),
      ],
    );
  }
}

class _SortMenu extends StatelessWidget {
  const _SortMenu({required this.value, required this.onChanged});

  final CarSort value;
  final ValueChanged<CarSort> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<CarSort>(
      tooltip: CatalogCopy.sortCars,
      onOpened: () => FocusManager.instance.primaryFocus?.unfocus(),
      onSelected: onChanged,
      itemBuilder: (context) => [
        for (final sort in CarSort.values)
          PopupMenuItem(
            value: sort,
            child: Text(
              sort.label,
              style: TextStyle(
                fontWeight: sort == value ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                value.label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    );
  }
}
