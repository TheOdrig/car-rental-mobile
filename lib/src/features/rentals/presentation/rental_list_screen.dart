import 'dart:async';

import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_cancel_dialog.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_widgets.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rentals_copy.dart';
import 'package:car_rental_mobile/src/shared/format.dart';
import 'package:car_rental_mobile/src/shared/presentation/car_image.dart';
import 'package:car_rental_mobile/src/shared/presentation/content_width.dart';
import 'package:car_rental_mobile/src/shared/presentation/refresh_area.dart';
import 'package:car_rental_mobile/src/shared/presentation/skeleton.dart';
import 'package:car_rental_mobile/src/shared/presentation/status_view.dart';
import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

enum RentalListStatus { loading, ready, failure }

@immutable
class RentalListViewState {
  const RentalListViewState({
    required this.today,
    this.status = RentalListStatus.ready,
    this.rentals = const [],
    this.tab = RentalTab.all,
    this.cancelDialog,
  });

  final DateTime today;
  final RentalListStatus status;
  final List<Rental> rentals;
  final RentalTab tab;
  final CancelDialogState? cancelDialog;
}

class RentalListScreen extends StatelessWidget {
  const RentalListScreen({
    required this.state,
    required this.onTabChanged,
    required this.onRetry,
    required this.onBrowseCars,
    required this.onOpenRental,
    required this.onAction,
    required this.onKeepRental,
    required this.onConfirmCancel,
    this.onRefresh,
    this.payEnabled = true,
    super.key,
  });

  final RentalListViewState state;
  final ValueChanged<RentalTab> onTabChanged;
  final VoidCallback onRetry;
  final VoidCallback onBrowseCars;
  final ValueChanged<Rental> onOpenRental;
  final void Function(RentalAction action, Rental rental) onAction;
  final VoidCallback onKeepRental;
  final VoidCallback onConfirmCancel;
  final Future<void> Function()? onRefresh;
  final bool payEnabled;

  @override
  Widget build(BuildContext context) {
    return CancelDialogLayer(
      dialog: state.cancelDialog,
      onKeep: onKeepRental,
      onConfirm: onConfirmCancel,
      child: _body(context),
    );
  }

  Widget _body(BuildContext context) {
    final theme = Theme.of(context);
    if (state.status == RentalListStatus.failure) {
      return ListView(
        padding: centeredPadding(context, top: 16, bottom: 16),
        children: [
          StateMessage(
            icon: Icons.error_outline,
            title: RentalsCopy.listErrorTitle,
            description: RentalsCopy.listErrorMessage,
            action: OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text(RentalsCopy.tryAgain),
            ),
          ),
        ],
      );
    }
    final loading = state.status == RentalListStatus.loading;
    final counts = tabCounts(state.rentals, state.today);
    final shown = rentalsForTab(state.rentals, state.tab, state.today);
    final list = ListView(
      physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
      padding: centeredPadding(context, top: 16, bottom: 24),
      children: [
        Semantics(
          header: true,
          child: Text(
            RentalsCopy.rentalsTitle,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          RentalsCopy.rentalsDescription,
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        if (loading)
          const Row(
            children: [
              Expanded(child: SkeletonBox(height: 72)),
              SizedBox(width: 12),
              Expanded(child: SkeletonBox(height: 72)),
            ],
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _StatTile(
                  icon: Icons.history,
                  label: RentalsCopy.totalRentals,
                  value: formatNumber(state.rentals.length),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatTile(
                  icon: Icons.event_available_outlined,
                  label: RentalsCopy.activeTrips,
                  value: formatNumber(counts[RentalTab.active] ?? 0),
                  success: true,
                ),
              ),
            ],
          ),
        const SizedBox(height: 16),
        if (loading)
          const Row(
            children: [
              SkeletonBox(width: 72, height: 32),
              SizedBox(width: 16),
              SkeletonBox(width: 72, height: 32),
              SizedBox(width: 16),
              SkeletonBox(width: 72, height: 32),
            ],
          )
        else
          _Tabs(selected: state.tab, counts: counts, onChanged: onTabChanged),
        const SizedBox(height: 16),
        if (loading)
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            const _RentalCardSkeleton(),
          ]
        else if (shown.isEmpty)
          StateMessage(
            icon: Icons.directions_car_outlined,
            title: RentalsCopy.emptyTitle(state.tab),
            description: RentalsCopy.emptyDescription(state.tab),
            action: state.tab == RentalTab.all
                ? FilledButton(
                    onPressed: onBrowseCars,
                    child: const Text(RentalsCopy.browseCars),
                  )
                : null,
          )
        else
          for (var i = 0; i < shown.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            RentalSummaryCard(
              rental: shown[i],
              today: state.today,
              payEnabled: payEnabled,
              onOpen: () => onOpenRental(shown[i]),
              onAction: (action) => onAction(action, shown[i]),
            ),
          ],
      ],
    );
    final refresh = onRefresh;
    return refresh == null
        ? list
        : RefreshArea(onRefresh: refresh, child: list);
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    this.success = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool success;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outline),
        borderRadius: BorderRadius.circular(tokens.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: success
                    ? tokens.successSubtleForeground
                    : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: success ? tokens.successSubtleForeground : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _Tabs extends StatefulWidget {
  const _Tabs({
    required this.selected,
    required this.counts,
    required this.onChanged,
  });

  final RentalTab selected;
  final Map<RentalTab, int> counts;
  final ValueChanged<RentalTab> onChanged;

  @override
  State<_Tabs> createState() => _TabsState();
}

class _TabsState extends State<_Tabs> {
  final Map<RentalTab, GlobalKey> _keys = {
    for (final tab in RentalTab.values) tab: GlobalKey(),
  };

  @override
  void didUpdateWidget(_Tabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected == widget.selected) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _keys[widget.selected]?.currentContext;
      if (target == null || !mounted) return;
      final reduce = MediaQuery.disableAnimationsOf(context);
      unawaited(
        Scrollable.ensureVisible(
          target,
          alignment: 0.5,
          duration: reduce ? Duration.zero : const Duration(milliseconds: 200),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: scheme.outline)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(right: 16),
        child: Row(
          children: [
            for (final tab in RentalTab.values)
              KeyedSubtree(
                key: _keys[tab],
                child: _TabButton(
                  tab: tab,
                  count: widget.counts[tab] ?? 0,
                  selected: tab == widget.selected,
                  onTap: () => widget.onChanged(tab),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.tab,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final RentalTab tab;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: '${tab.label}, $count',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? scheme.primary : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tab.label,
                style: TextStyle(fontWeight: FontWeight.w500, color: color),
              ),
              const SizedBox(width: 6),
              Container(
                constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? scheme.primary
                      : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? scheme.onPrimary
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RentalSummaryCard extends StatelessWidget {
  const RentalSummaryCard({
    required this.rental,
    required this.today,
    required this.onOpen,
    required this.onAction,
    this.payEnabled = true,
    super.key,
  });

  final Rental rental;
  final DateTime today;
  final VoidCallback onOpen;
  final ValueChanged<RentalAction> onAction;
  final bool payEnabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    final car = rental.car;
    final name = car?.name ?? '';
    final active = rental.status == RentalStatus.inUse;
    final actions = [
      for (final action in actionsFor(rental, today))
        if (payEnabled || action != RentalAction.pay) action,
    ];
    final payClosed =
        payEnabled &&
        rental.status == RentalStatus.confirmed &&
        !isPaymentWindowOpen(rental.paymentOpensOn, today);
    final opensOn = rental.paymentOpensOn;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: scheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.radiusLg),
        side: BorderSide(
          color: active ? scheme.primary : scheme.outline,
          width: active ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onOpen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CarImage(
                  url: car?.thumbnailUrl,
                  label: name,
                  aspectRatio: 16 / 7,
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  rentalReference(rental.id),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                Text(
                                  name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          RentalStatusBadge(status: rental.status),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 16,
                            color: scheme.onSurfaceVariant,
                          ),
                          Text(
                            formatDate(rental.startDate),
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                          Icon(
                            Icons.arrow_forward,
                            size: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                          Text(
                            formatDate(rental.endDate),
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              formatDays(rental.days),
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (rental.status == RentalStatus.cancelled) ...[
                        const SizedBox(height: 8),
                        RentalCancellationNotice(
                          cancelledBy: rental.cancelledBy,
                          reason: rental.cancellationReason,
                        ),
                      ],
                      const SizedBox(height: 8),
                      RentalPaymentNote(rental: rental, payEnabled: payEnabled),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: scheme.outline),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatMoney(rental.totalPrice, rental.currency),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final action in actions)
                        _ActionButton(
                          action: action,
                          disabled: action == RentalAction.pay && payClosed,
                          onPressed: () => onAction(action),
                        ),
                    ],
                  ),
                  if (payClosed && opensOn != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      RentalsCopy.paymentOpensOn(formatDate(opensOn)),
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.action,
    required this.disabled,
    required this.onPressed,
  });

  final RentalAction action;
  final bool disabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const size = Size(0, 44);
    final callback = disabled ? null : onPressed;
    final label = Text(action.label);
    return switch (action) {
      RentalAction.view => TextButton(
        style: TextButton.styleFrom(minimumSize: size),
        onPressed: callback,
        child: label,
      ),
      RentalAction.cancel => OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: size,
          foregroundColor: scheme.error,
          side: BorderSide(color: scheme.error),
        ),
        onPressed: callback,
        child: label,
      ),
      RentalAction.pay || RentalAction.bookAgain => FilledButton(
        style: FilledButton.styleFrom(minimumSize: size),
        onPressed: callback,
        child: label,
      ),
    };
  }
}

class _RentalCardSkeleton extends StatelessWidget {
  const _RentalCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return const SkeletonFrame(
      large: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(aspectRatio: 16 / 7, child: SkeletonBox(height: 100)),
          Padding(
            padding: EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 64, height: 12),
                SizedBox(height: 8),
                SkeletonBox(width: 180, height: 20),
                SizedBox(height: 12),
                SkeletonBox(width: 220),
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
