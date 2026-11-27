import 'package:car_rental_mobile/src/features/catalog/domain/car_detail.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/price_preview.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/booking_card.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_copy.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rentals_copy.dart';
import 'package:car_rental_mobile/src/shared/format.dart';
import 'package:car_rental_mobile/src/shared/presentation/car_image.dart';
import 'package:car_rental_mobile/src/shared/presentation/content_width.dart';
import 'package:car_rental_mobile/src/shared/presentation/notice_banner.dart';
import 'package:car_rental_mobile/src/shared/presentation/section_card.dart';
import 'package:car_rental_mobile/src/shared/presentation/skeleton.dart';
import 'package:car_rental_mobile/src/shared/presentation/status_view.dart';
import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

enum RentalRequestStatus {
  loading,
  loadFailed,
  carNotFound,
  missingDates,
  invalidDates,
  ready,
}

enum RentalSubmitPhase { idle, submitting, success, uncertain }

@immutable
class RentalRequestViewState {
  const RentalRequestViewState({
    this.status = RentalRequestStatus.ready,
    this.car,
    this.startDate,
    this.endDate,
    this.pricePhase = PricePhase.ready,
    this.price,
    this.notes = '',
    this.submit = RentalSubmitPhase.idle,
    this.errorMessage,
    this.blockedMessage,
    this.invalidDatesMessage,
    this.createdRentalId,
  });

  final RentalRequestStatus status;
  final CarDetail? car;
  final DateTime? startDate;
  final DateTime? endDate;
  final PricePhase pricePhase;
  final PricePreview? price;
  final String notes;
  final RentalSubmitPhase submit;
  final String? errorMessage;
  final String? blockedMessage;
  final String? invalidDatesMessage;
  final int? createdRentalId;

  bool get canSubmit =>
      submit == RentalSubmitPhase.idle &&
      pricePhase != PricePhase.loading &&
      blockedMessage == null;
}

class RentalRequestScreen extends StatelessWidget {
  const RentalRequestScreen({
    required this.state,
    required this.onBack,
    required this.onNotesChanged,
    required this.onSubmit,
    required this.onRetry,
    required this.onBrowseCars,
    required this.onChooseDifferentDates,
    required this.onOpenRentals,
    required this.onCheckAgain,
    required this.onViewBooking,
    required this.onReturnHome,
    super.key,
  });

  final RentalRequestViewState state;
  final VoidCallback onBack;
  final ValueChanged<String> onNotesChanged;
  final VoidCallback onSubmit;
  final VoidCallback onRetry;
  final VoidCallback onBrowseCars;
  final VoidCallback onChooseDifferentDates;
  final VoidCallback onOpenRentals;
  final VoidCallback onCheckAgain;
  final VoidCallback onViewBooking;
  final VoidCallback onReturnHome;

  @override
  Widget build(BuildContext context) {
    final success = state.submit == RentalSubmitPhase.success;
    return Scaffold(
      appBar: AppBar(
        leading: success
            ? CloseButton(onPressed: onReturnHome)
            : BackButton(onPressed: onBack),
        automaticallyImplyLeading: false,
        title: const Text(RentalsCopy.checkoutTitle),
        backgroundColor: Theme.of(context).colorScheme.surface,
        scrolledUnderElevation: 0,
      ),
      body: switch (state.status) {
        RentalRequestStatus.loading => const _RequestSkeleton(),
        RentalRequestStatus.loadFailed => ListView(
          padding: centeredPadding(context, top: 16, bottom: 16),
          children: [
            StateMessage(
              icon: Icons.error_outline,
              title: RentalsCopy.carLoadErrorTitle,
              description: RentalsCopy.carLoadErrorMessage,
              action: OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text(RentalsCopy.tryAgain),
              ),
            ),
          ],
        ),
        RentalRequestStatus.carNotFound => ListView(
          padding: centeredPadding(context, top: 16, bottom: 16),
          children: const [
            StateMessage(
              icon: Icons.directions_car_outlined,
              title: RentalsCopy.carNotFoundTitle,
              description: RentalsCopy.carNotFoundMessage,
            ),
          ],
        ),
        RentalRequestStatus.missingDates => ListView(
          padding: centeredPadding(context, top: 16, bottom: 16),
          children: [
            StateMessage(
              icon: Icons.event_busy_outlined,
              title: RentalsCopy.missingTitle,
              description: RentalsCopy.missingDescription,
              action: FilledButton(
                onPressed: onBrowseCars,
                child: const Text(RentalsCopy.browseCars),
              ),
            ),
          ],
        ),
        RentalRequestStatus.invalidDates => ListView(
          padding: centeredPadding(context, top: 16, bottom: 16),
          children: [
            StateMessage(
              icon: Icons.event_busy_outlined,
              title: RentalsCopy.invalidDatesTitle,
              description: state.invalidDatesMessage ?? '',
              action: FilledButton(
                onPressed: onChooseDifferentDates,
                child: const Text(RentalsCopy.chooseDifferentDates),
              ),
            ),
          ],
        ),
        RentalRequestStatus.ready =>
          success ? _SuccessBody(screen: this) : _FormBody(screen: this),
      },
    );
  }
}

class _FormBody extends StatefulWidget {
  const _FormBody({required this.screen});

  final RentalRequestScreen screen;

  @override
  State<_FormBody> createState() => _FormBodyState();
}

class _FormBodyState extends State<_FormBody> {
  late final TextEditingController _notes;

  @override
  void initState() {
    super.initState();
    _notes = TextEditingController(text: widget.screen.state.notes);
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = widget.screen;
    final state = screen.state;
    final car = state.car!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    final submitting = state.submit == RentalSubmitPhase.submitting;
    final uncertain = state.submit == RentalSubmitPhase.uncertain;
    final banner = state.blockedMessage ?? state.errorMessage;
    return ListView(
      padding: centeredPadding(context, top: 8, bottom: 24),
      children: [
        SectionCard(
          title: car.name,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (car.transmissionType != null)
                  _Chip(label: car.transmissionType!),
                if (car.fuelType != null) _Chip(label: car.fuelType!),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(tokens.radiusMd),
              child: CarImage(url: car.imageUrl, label: car.name),
            ),
            const SizedBox(height: 16),
            _DateLine(
              label: CatalogCopy.startDate,
              value: state.startDate,
              filled: true,
            ),
            const SizedBox(height: 12),
            _DateLine(
              label: CatalogCopy.endDate,
              value: state.endDate,
              filled: false,
            ),
            const SizedBox(height: 16),
            PricePreviewView(
              phase: state.pricePhase,
              preview: state.price,
              currency: car.currency,
            ),
          ],
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: RentalsCopy.notesTitle,
          icon: Icons.description_outlined,
          children: [
            Text(
              RentalsCopy.notesOptional,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _notes,
              enabled: !submitting && !uncertain,
              maxLength: requestNotesMaxLength,
              maxLines: 4,
              buildCounter: (
                context, {
                required currentLength,
                required isFocused,
                required maxLength,
              }) => null,
              onChanged: screen.onNotesChanged,
              decoration: const InputDecoration(
                hintText: RentalsCopy.notesHint,
              ),
            ),
            const SizedBox(height: 4),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _notes,
              builder: (context, value, _) => Text(
                RentalsCopy.notesCounter(value.text.length),
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              RentalsCopy.notesHelp,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: RentalsCopy.howTitle,
          icon: Icons.schedule,
          children: [
            for (var i = 0; i < RentalsCopy.howSteps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 24,
                      child: Text(
                        '${i + 1}.',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        RentalsCopy.howSteps[i],
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (uncertain) ...[
          const _UncertainPanel(),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: screen.onOpenRentals,
                  child: const Text(RentalsCopy.myRentals),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: screen.onCheckAgain,
                  child: const Text(RentalsProposedCopy.checkAgain),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ] else if (banner != null) ...[
          NoticeBanner.error(message: banner),
          const SizedBox(height: 12),
        ],
        FilledButton(
          onPressed: state.canSubmit ? screen.onSubmit : null,
          child: submitting
              ? const Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    Text(RentalsCopy.processing),
                  ],
                )
              : const Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(RentalsCopy.requestRental),
                    Icon(Icons.arrow_forward, size: 18),
                  ],
                ),
        ),
        if (uncertain) ...[
          const SizedBox(height: 8),
          Text(
            RentalsProposedCopy.uncertainPaused,
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lock_outline, size: 16, color: scheme.onSurfaceVariant),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                RentalsCopy.noPaymentNote,
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _DateLine extends StatelessWidget {
  const _DateLine({
    required this.label,
    required this.value,
    required this.filled,
  });

  final String label;
  final DateTime? value;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: filled ? scheme.primary : scheme.surface,
              border: Border.all(color: scheme.primary, width: 2),
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              Text(
                value == null ? '' : formatDate(value!),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _UncertainPanel extends StatelessWidget {
  const _UncertainPanel();

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final color = tokens.warningSubtleForeground;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: tokens.warningSubtle,
          border: Border.all(color: color.withValues(alpha: 0.3)),
          borderRadius: BorderRadius.circular(tokens.radiusMd),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.help_outline, size: 20, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    RentalsProposedCopy.uncertainTitle,
                    style: TextStyle(fontWeight: FontWeight.w700, color: color),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    RentalsProposedCopy.uncertainBody,
                    style: TextStyle(color: color),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuccessBody extends StatelessWidget {
  const _SuccessBody({required this.screen});

  final RentalRequestScreen screen;

  @override
  Widget build(BuildContext context) {
    final state = screen.state;
    final car = state.car!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    final start = state.startDate;
    final end = state.endDate;
    return SafeArea(
      top: false,
      child: ListView(
        padding: centeredPadding(context, top: 8, bottom: 24),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: tokens.success,
              borderRadius: BorderRadius.circular(tokens.radiusLg),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.check_circle_outline,
                  size: 48,
                  color: scheme.surface,
                ),
                const SizedBox(height: 12),
                Semantics(
                  header: true,
                  liveRegion: true,
                  child: Text(
                    RentalsCopy.successTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.surface,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  RentalsCopy.successSubtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.surface),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Column(
              children: [
                Text(
                  RentalsCopy.bookingReference,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 4),
                Text(
                  rentalReference(state.createdRentalId ?? 0),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: RentalsCopy.bookingDetails,
            children: [
              LabeledRow(label: RentalsCopy.vehicle, value: car.name),
              if (start != null && end != null) ...[
                const SizedBox(height: 8),
                LabeledRow(
                  label: RentalsCopy.rentalPeriod,
                  value: '${formatDate(start)} - ${formatDate(end)}',
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: tokens.primarySubtle,
              borderRadius: BorderRadius.circular(tokens.radiusLg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.schedule,
                      size: 20,
                      color: tokens.primarySubtleForeground,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        RentalsCopy.whatsNext,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: tokens.primarySubtleForeground,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _Next(
                  icon: Icons.mail_outline,
                  text: RentalsCopy.nextReview,
                  color: tokens.primarySubtleForeground,
                ),
                const SizedBox(height: 12),
                _Next(
                  icon: Icons.credit_card,
                  text: RentalsCopy.nextCardHold,
                  color: tokens.primarySubtleForeground,
                ),
                const SizedBox(height: 12),
                _Next(
                  icon: Icons.timer_outlined,
                  text: RentalsProposedCopy.expiresNote,
                  color: tokens.primarySubtleForeground,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: screen.onViewBooking,
            child: const Text(RentalsCopy.viewBookingDetails),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: screen.onReturnHome,
            child: const Text(RentalsCopy.returnToHome),
          ),
        ],
      ),
    );
  }
}

class _Next extends StatelessWidget {
  const _Next({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: TextStyle(color: color)),
        ),
      ],
    );
  }
}

class _RequestSkeleton extends StatelessWidget {
  const _RequestSkeleton();

  @override
  Widget build(BuildContext context) {
    return SkeletonList(
      padding: centeredPadding(context, top: 16, bottom: 16),
      children: const [
        SkeletonBox(width: 180, height: 24),
        SizedBox(height: 12),
        SkeletonBox(width: 120),
        SizedBox(height: 16),
        AspectRatio(aspectRatio: 16 / 10, child: SkeletonBox(height: 160)),
        SizedBox(height: 16),
        SkeletonBox(width: 140),
        SizedBox(height: 12),
        SkeletonBox(width: 140),
        SizedBox(height: 24),
        SkeletonBox(width: 96, height: 32),
        SizedBox(height: 24),
        SkeletonBox(height: 48),
      ],
    );
  }
}
