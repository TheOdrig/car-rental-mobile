import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_rules.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_list_screen.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_widgets.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damages_copy.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/secure_image.dart';
import 'package:car_rental_mobile/src/shared/format.dart';
import 'package:car_rental_mobile/src/shared/presentation/content_width.dart';
import 'package:car_rental_mobile/src/shared/presentation/notice_banner.dart';
import 'package:car_rental_mobile/src/shared/presentation/refresh_area.dart';
import 'package:car_rental_mobile/src/shared/presentation/section_card.dart';
import 'package:car_rental_mobile/src/shared/presentation/skeleton.dart';
import 'package:car_rental_mobile/src/shared/presentation/status_view.dart';
import 'package:flutter/material.dart';

enum DamageDetailStatus { loading, ready, notFound, failure }

@immutable
class DamageDetailViewState {
  const DamageDetailViewState({
    this.status = DamageDetailStatus.ready,
    this.damage,
  });

  final DamageDetailStatus status;
  final DamageReport? damage;
}

class DamageDetailScreen extends StatelessWidget {
  const DamageDetailScreen({
    required this.state,
    required this.imageBuilder,
    required this.onBack,
    required this.onRetry,
    required this.onDispute,
    required this.onOpenRental,
    this.onOpenPhoto,
    this.onRefresh,
    super.key,
  });

  final DamageDetailViewState state;
  final SecureImageBuilder imageBuilder;
  final VoidCallback onBack;
  final VoidCallback onRetry;
  final Future<void> Function()? onRefresh;
  final VoidCallback onDispute;
  final ValueChanged<int> onOpenRental;
  final ValueChanged<DamagePhoto>? onOpenPhoto;

  Widget _refreshable(Widget body) {
    final refresh = onRefresh;
    return refresh == null
        ? body
        : RefreshArea(onRefresh: refresh, child: body);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: onBack),
        title: const Text(DamagesCopy.detailTitle),
        backgroundColor: Theme.of(context).colorScheme.surface,
        scrolledUnderElevation: 0,
      ),
      body: _refreshable(switch (state.status) {
        DamageDetailStatus.loading => const _Skeleton(),
        DamageDetailStatus.notFound => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: centeredPadding(context, top: 16, bottom: 16),
          children: [
            StateMessage(
              icon: Icons.report_problem_outlined,
              title: DamagesCopy.notFoundTitle,
              description: DamagesCopy.notFoundMessage,
              action: OutlinedButton(
                onPressed: onBack,
                child: const Text(DamagesCopy.goBack),
              ),
            ),
          ],
        ),
        DamageDetailStatus.failure => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: centeredPadding(context, top: 16, bottom: 16),
          children: [
            NoticeBanner.error(
              title: DamagesCopy.detailErrorTitle,
              message: DamagesCopy.detailErrorMessage,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text(DamagesCopy.tryAgain),
            ),
          ],
        ),
        DamageDetailStatus.ready => _Ready(screen: this),
      }),
    );
  }
}

class _Ready extends StatelessWidget {
  const _Ready({required this.screen});

  final DamageDetailScreen screen;

  @override
  Widget build(BuildContext context) {
    final damage = screen.state.damage!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final currency = damage.currency ?? defaultDamageCurrency;
    final resolved = damage.resolvedAt != null;
    final repair = damage.repairCostEstimate;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: centeredPadding(context, top: 8, bottom: 24),
      children: [
        Semantics(
          header: true,
          child: Text(
            DamagesCopy.detailTitle,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          DamagesCopy.reportedOn(formatDate(damage.reportedAt)),
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        if (canDisputeDamage(damage.status)) ...[
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: screen.onDispute,
            child: const Text(DamagesCopy.disputeCharge),
          ),
        ],
        const SizedBox(height: 16),
        SectionCard(
          title: DamagesCopy.damageInformation,
          children: [
            _Field(
              label: DamagesCopy.status,
              child: DamageStatusBadge(status: damage.status),
            ),
            _Field(
              label: DamagesCopy.severity,
              child: DamageSeverityBadge(severity: damage.severity),
            ),
            _TextField(
              label: DamagesCopy.category,
              value: DamagesCopy.categoryLabel(damage.category),
            ),
            _TextField(
              label: DamagesCopy.location,
              value: (damage.damageLocation?.isNotEmpty ?? false)
                  ? damage.damageLocation!
                  : DamagesCopy.notSpecified,
            ),
            _TextField(
              label: DamagesCopy.description,
              value: damage.description,
              last: true,
            ),
          ],
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: DamagesCopy.rentalDetails,
          children: [
            _TextField(
              label: DamagesCopy.vehicle,
              value: damageVehicleLabel(damage),
            ),
            _Field(
              label: DamagesCopy.rental,
              last: true,
              child: InkWell(
                onTap: () => screen.onOpenRental(damage.rentalId),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    rentalReference(damage.rentalId),
                    style: TextStyle(
                      color: scheme.primary,
                      fontWeight: FontWeight.w500,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (repair != null) ...[
          const SizedBox(height: 16),
          SectionCard(
            title: DamagesCopy.costDetails,
            children: [
              _TextField(
                label: DamagesCopy.repairCost,
                value: formatMoney(repair, currency),
                strong: true,
              ),
              _TextField(
                label: DamagesCopy.yourLiability,
                value: formatMoney(damage.customerLiability ?? 0, currency),
                strong: true,
                valueColor: scheme.error,
              ),
              _TextField(
                label: DamagesCopy.insuranceCoverage,
                value: damage.insuranceCoverage == true
                    ? DamagesCopy.yes
                    : DamagesCopy.no,
                last: damage.assessedAt == null,
              ),
              if (damage.assessedAt != null)
                _TextField(
                  label: DamagesCopy.assessedOn,
                  value: formatDate(damage.assessedAt!),
                  last: true,
                ),
            ],
          ),
        ],
        if (hasDisputeActivity(damage)) ...[
          const SizedBox(height: 16),
          SectionCard(
            title: resolved
                ? DamagesCopy.disputeResolvedTitle
                : DamagesCopy.disputeOpenTitle,
            children: [
              if (damage.disputedAt != null)
                _TextField(
                  label: DamagesCopy.disputedOn,
                  value: formatDateTime(damage.disputedAt!),
                ),
              if (damage.originalLiability != null)
                _TextField(
                  label: DamagesCopy.originalLiability,
                  value: formatMoney(damage.originalLiability!, currency),
                ),
              if (resolved && damage.customerLiability != null)
                _TextField(
                  label: DamagesCopy.finalLiability,
                  value: formatMoney(damage.customerLiability!, currency),
                ),
              if (damage.refundAmount != null)
                _TextField(
                  label: DamagesCopy.refunded,
                  value: formatMoney(damage.refundAmount!, currency),
                ),
              if (damage.resolvedAt != null)
                _TextField(
                  label: DamagesCopy.resolvedOn,
                  value: formatDateTime(damage.resolvedAt!),
                ),
              if (damage.disputeReason?.isNotEmpty ?? false)
                _TextField(
                  label: DamagesCopy.yourReason,
                  value: damage.disputeReason!,
                ),
              if (damage.disputeComments?.isNotEmpty ?? false)
                _TextField(
                  label: DamagesCopy.yourComments,
                  value: damage.disputeComments!,
                ),
              if (damage.resolutionNotes?.isNotEmpty ?? false)
                _TextField(
                  label: DamagesCopy.teamNotes,
                  value: damage.resolutionNotes!,
                  last: true,
                ),
            ],
          ),
        ],
        if (damage.photos.isNotEmpty) ...[
          const SizedBox(height: 16),
          SectionCard(
            title: DamagesCopy.photos,
            children: [
              GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final photo in damage.photos)
                    DamagePhotoTile(
                      photo: photo,
                      imageBuilder: screen.imageBuilder,
                      onTap: screen.onOpenPhoto == null
                          ? null
                          : () => screen.onOpenPhoto!(photo),
                    ),
                ],
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.child, this.last = false});

  final String label;
  final Widget child;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          child,
        ],
      ),
    );
  }
}

class _TextField extends StatelessWidget {
  const _TextField({
    required this.label,
    required this.value,
    this.strong = false,
    this.last = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool strong;
  final bool last;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return _Field(
      label: label,
      last: last,
      child: Text(
        value,
        style: TextStyle(
          fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
          fontSize: strong ? 20 : null,
          color: valueColor,
        ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return SkeletonList(
      padding: centeredPadding(context, top: 16, bottom: 16),
      children: const [
        SkeletonBox(width: 192, height: 28),
        SizedBox(height: 8),
        SkeletonBox(width: 128),
        SizedBox(height: 24),
        SkeletonBox(height: 200),
        SizedBox(height: 16),
        SkeletonBox(height: 120),
      ],
    );
  }
}
