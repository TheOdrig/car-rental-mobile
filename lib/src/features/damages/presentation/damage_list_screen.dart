import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_rules.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_widgets.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damages_copy.dart';
import 'package:car_rental_mobile/src/shared/format.dart';
import 'package:car_rental_mobile/src/shared/presentation/content_width.dart';
import 'package:car_rental_mobile/src/shared/presentation/refresh_area.dart';
import 'package:car_rental_mobile/src/shared/presentation/skeleton.dart';
import 'package:car_rental_mobile/src/shared/presentation/status_view.dart';
import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

enum DamageListStatus { loading, ready, failure }

@immutable
class DamageListViewState {
  const DamageListViewState({
    this.status = DamageListStatus.ready,
    this.damages = const [],
  });

  final DamageListStatus status;
  final List<DamageReport> damages;
}

const defaultDamageCurrency = 'USD';

class DamageListScreen extends StatelessWidget {
  const DamageListScreen({
    required this.state,
    required this.onBack,
    required this.onRetry,
    required this.onOpenDamage,
    required this.onDispute,
    this.onRefresh,
    super.key,
  });

  final DamageListViewState state;
  final VoidCallback onBack;
  final VoidCallback onRetry;
  final Future<void> Function()? onRefresh;
  final ValueChanged<int> onOpenDamage;
  final ValueChanged<DamageReport> onDispute;

  Widget _refreshable(Widget body) {
    final refresh = onRefresh;
    return refresh == null
        ? body
        : RefreshArea(onRefresh: refresh, child: body);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: onBack),
        title: const Text(DamagesCopy.listTitle),
        backgroundColor: theme.colorScheme.surface,
        scrolledUnderElevation: 0,
      ),
      body: _refreshable(switch (state.status) {
        DamageListStatus.loading => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: centeredPadding(context, top: 16, bottom: 16),
          children: [
            for (var i = 0; i < 3; i++) ...[
              const _SkeletonCard(),
              const SizedBox(height: 12),
            ],
          ],
        ),
        DamageListStatus.failure => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: centeredPadding(context, top: 16, bottom: 16),
          children: [
            StateMessage(
              icon: Icons.error_outline,
              title: DamagesCopy.listErrorTitle,
              description: DamagesCopy.listErrorMessage,
              action: OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text(DamagesCopy.tryAgain),
              ),
            ),
          ],
        ),
        DamageListStatus.ready when state.damages.isEmpty => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: centeredPadding(context, top: 16, bottom: 16),
          children: const [
            StateMessage(
              icon: Icons.warning_amber_rounded,
              title: DamagesCopy.emptyTitle,
              description: DamagesCopy.emptyDescription,
            ),
          ],
        ),
        DamageListStatus.ready => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: centeredPadding(context, top: 8, bottom: 24),
          children: [
            Text(
              DamagesCopy.listDescription,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            for (final damage in state.damages) ...[
              DamageCard(
                damage: damage,
                onOpen: () => onOpenDamage(damage.id),
                onDispute: () => onDispute(damage),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      }),
    );
  }
}

class DamageCard extends StatelessWidget {
  const DamageCard({
    required this.damage,
    required this.onOpen,
    required this.onDispute,
    super.key,
  });

  final DamageReport damage;
  final VoidCallback onOpen;
  final VoidCallback onDispute;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    final liability = damage.customerLiability;
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: scheme.outline),
        borderRadius: BorderRadius.circular(tokens.radiusLg),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: tokens.warningSubtle,
                      borderRadius: BorderRadius.circular(tokens.radiusLg),
                    ),
                    child: Icon(
                      Icons.warning_amber_rounded,
                      size: 20,
                      color: tokens.warningSubtleForeground,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              damageVehicleLabel(damage),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            DamageStatusBadge(status: damage.status),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          damage.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            DamageSeverityBadge(severity: damage.severity),
                            Text(
                              formatDate(damage.reportedAt),
                              style: TextStyle(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                        if (liability != null && liability > 0) ...[
                          const SizedBox(height: 8),
                          Text.rich(
                            TextSpan(
                              text: '${DamagesCopy.yourLiability}: ',
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                              ),
                              children: [
                                TextSpan(
                                  text: formatMoney(
                                    liability,
                                    damage.currency ?? defaultDamageCurrency,
                                  ),
                                  style: TextStyle(color: scheme.error),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
                ],
              ),
            ),
          ),
          if (canDisputeDamage(damage.status))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton(
                  onPressed: onDispute,
                  child: const Text(DamagesCopy.disputeCharge),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    return SkeletonFrame(
      padding: const EdgeInsets.all(16),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(width: 40, height: 40),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 128, height: 20),
                SizedBox(height: 8),
                SkeletonBox(height: 16),
                SizedBox(height: 8),
                Row(
                  children: [
                    SkeletonBox(width: 64, height: 20),
                    SizedBox(width: 8),
                    SkeletonBox(width: 80),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
