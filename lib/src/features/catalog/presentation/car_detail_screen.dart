import 'package:car_rental_mobile/src/features/catalog/domain/availability_calendar.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_detail.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/price_preview.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/similar_car.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/availability_calendar_view.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/booking_card.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_copy.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_widgets.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/similar_cars_section.dart';
import 'package:car_rental_mobile/src/shared/format.dart';
import 'package:car_rental_mobile/src/shared/presentation/car_image.dart';
import 'package:car_rental_mobile/src/shared/presentation/content_width.dart';
import 'package:car_rental_mobile/src/shared/presentation/skeleton.dart';
import 'package:car_rental_mobile/src/shared/presentation/status_view.dart';
import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

enum CarDetailStatus { loading, ready, notFound, failure }

@immutable
class CarDetailViewState {
  const CarDetailViewState({
    required this.today,
    this.status = CarDetailStatus.ready,
    this.car,
    this.calendar,
    this.startDate,
    this.endDate,
    this.startError,
    this.endError,
    this.rangeError,
    this.pricePhase = PricePhase.none,
    this.price,
    this.similar = const [],
    this.signedIn = false,
    this.calendarFailed = false,
  });

  final DateTime today;
  final CarDetailStatus status;
  final CarDetail? car;
  final AvailabilityCalendar? calendar;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? startError;
  final String? endError;
  final String? rangeError;
  final PricePhase pricePhase;
  final PricePreview? price;
  final List<SimilarCar> similar;
  final bool signedIn;
  final bool calendarFailed;
}

class CarDetailScreen extends StatelessWidget {
  const CarDetailScreen({
    required this.state,
    required this.onBack,
    required this.onRetry,
    required this.onBrowseCars,
    required this.onMonthChange,
    required this.onPickStart,
    required this.onPickEnd,
    required this.onLogin,
    required this.onRequestRental,
    required this.onOpenSimilar,
    this.onRetryCalendar,
    super.key,
  });

  final CarDetailViewState state;
  final VoidCallback onBack;
  final VoidCallback onRetry;
  final VoidCallback onBrowseCars;
  final ValueChanged<String> onMonthChange;
  final VoidCallback onPickStart;
  final VoidCallback onPickEnd;
  final VoidCallback onLogin;
  final VoidCallback onRequestRental;
  final ValueChanged<int> onOpenSimilar;
  final VoidCallback? onRetryCalendar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: onBack),
        backgroundColor: Theme.of(context).colorScheme.surface,
        scrolledUnderElevation: 0,
      ),
      body: switch (state.status) {
        CarDetailStatus.loading => const _DetailSkeleton(),
        CarDetailStatus.notFound => ListView(
          padding: centeredPadding(context, top: 16, bottom: 16),
          children: [
            StateMessage(
              icon: Icons.directions_car_outlined,
              title: CatalogCopy.notFoundTitle,
              description: CatalogCopy.notFoundDescription,
              action: FilledButton(
                onPressed: onBrowseCars,
                child: const Text(CatalogCopy.browseAllCars),
              ),
            ),
          ],
        ),
        CarDetailStatus.failure => ListView(
          padding: centeredPadding(context, top: 16, bottom: 16),
          children: [
            StateMessage(
              icon: Icons.error_outline,
              title: CatalogCopy.detailErrorTitle,
              description: CatalogCopy.detailErrorDescription,
              action: FilledButton(
                onPressed: onRetry,
                child: const Text(CatalogCopy.detailTryAgain),
              ),
            ),
          ],
        ),
        CarDetailStatus.ready => _ReadyBody(screen: this),
      },
    );
  }
}

class _ReadyBody extends StatelessWidget {
  const _ReadyBody({required this.screen});

  final CarDetailScreen screen;

  @override
  Widget build(BuildContext context) {
    final state = screen.state;
    final car = state.car!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final specs = <_SpecData>[
      if (car.fuelType != null)
        _SpecData(
          Icons.local_gas_station_outlined,
          CatalogCopy.specFuel,
          car.fuelType!,
        ),
      if (car.transmissionType != null)
        _SpecData(
          Icons.tune,
          CatalogCopy.specTransmission,
          car.transmissionType!,
        ),
      if (car.seats != null)
        _SpecData(Icons.people_outline, CatalogCopy.specSeats, '${car.seats}'),
      if (car.kilometer != null)
        _SpecData(
          Icons.speed,
          CatalogCopy.specMileage,
          '${formatNumber(car.kilometer!)} km',
        ),
      if (car.color != null)
        _SpecData(Icons.palette_outlined, CatalogCopy.specColor, car.color!),
      _SpecData(
        Icons.calendar_today_outlined,
        CatalogCopy.specYear,
        '${car.productionYear}',
      ),
    ];
    return ListView(
      padding: centeredPadding(context, top: 0, bottom: 32),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: CarImage(
            url: car.imageUrl,
            label: '${car.brand} ${car.model} ${car.productionYear}',
            aspectRatio: 16 / 9,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          car.name,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${car.productionYear}',
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        PriceText(
          amount: car.price,
          currency: car.currency,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 16),
        _SectionCard(
          title: CatalogCopy.specificationsTitle,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final half = (constraints.maxWidth - 16) / 2;
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  for (final spec in specs)
                    SizedBox(
                      width: half,
                      child: _Spec(data: spec),
                    ),
                ],
              );
            },
          ),
        ),
        if (car.notes != null && car.notes!.isNotEmpty) ...[
          const SizedBox(height: 16),
          _SectionCard(
            title: CatalogCopy.descriptionTitle,
            child: Text(
              car.notes!,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
        ],
        if (state.calendar != null || state.calendarFailed) ...[
          const SizedBox(height: 16),
          _SectionCard(
            title: CatalogCopy.availabilityTitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state.calendar != null)
                  AvailabilityCalendarView(
                    calendar: state.calendar!,
                    today: state.today,
                    onMonthChange: screen.onMonthChange,
                    selectionStart: state.startDate,
                    selectionEnd: state.endDate,
                  ),
                if (state.calendarFailed) ...[
                  if (state.calendar != null) const SizedBox(height: 12),
                  Text(
                    CatalogCopy.calendarEmpty,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  if (screen.onRetryCalendar != null)
                    TextButton(
                      onPressed: screen.onRetryCalendar,
                      child: const Text(CatalogCopy.tryAgain),
                    ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        _SectionCard(
          title: CatalogCopy.bookTitle,
          child: BookingCard(
            car: car,
            signedIn: state.signedIn,
            pricePhase: state.pricePhase,
            price: state.price,
            startDate: state.startDate,
            endDate: state.endDate,
            startError: state.startError,
            endError: state.endError,
            rangeError: state.rangeError,
            onPickStart: screen.onPickStart,
            onPickEnd: screen.onPickEnd,
            onLogin: screen.onLogin,
            onRequestRental: screen.onRequestRental,
          ),
        ),
        const SizedBox(height: 32),
        SimilarCarsSection(
          cars: state.similar,
          onOpenCar: screen.onOpenSimilar,
        ),
      ],
    );
  }
}

class _SpecData {
  const _SpecData(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;
}

class _Spec extends StatelessWidget {
  const _Spec({required this.data});

  final _SpecData data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(data.icon, size: 20, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                data.label,
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
              ),
              Text(
                data.value,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline),
        borderRadius: BorderRadius.circular(tokens.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return SkeletonList(
      padding: centeredPadding(context, top: 0, bottom: 32),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: const AspectRatio(
            aspectRatio: 16 / 9,
            child: SizedBox.expand(child: SkeletonBox(height: 200)),
          ),
        ),
        const SizedBox(height: 16),
        const SkeletonBox(width: 240, height: 36),
        const SizedBox(height: 8),
        const SkeletonBox(width: 80, height: 20),
        const SizedBox(height: 16),
        const SkeletonBox(width: 160, height: 48),
        const SizedBox(height: 16),
        const SkeletonBox(height: 256),
      ],
    );
  }
}
