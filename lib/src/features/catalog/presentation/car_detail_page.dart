import 'dart:async';

import 'package:car_rental_mobile/src/features/auth/application/session_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/application/car_detail_cubit.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/calendar_dates.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/booking_card.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/car_detail_screen.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_copy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

typedef RentalRequestCallback = void Function(
  int carId,
  DateTime start,
  DateTime end,
);

class CarDetailPage extends StatelessWidget {
  const CarDetailPage({
    required this.onBack,
    required this.onBrowseCars,
    required this.onLogin,
    required this.onRequestRental,
    required this.onOpenCar,
    super.key,
  });

  final VoidCallback onBack;
  final VoidCallback onBrowseCars;
  final VoidCallback onLogin;
  final RentalRequestCallback onRequestRental;
  final ValueChanged<int> onOpenCar;

  Future<void> _pickRange(BuildContext context, CarDetailCubit cubit) async {
    final first = cubit.firstSelectable;
    final last = cubit.lastSelectable;
    bool selectable(DateTime day, DateTime? selectedStart) {
      final date = dayOnly(day);
      final state = cubit.state;
      if (date.isBefore(first) || date.isAfter(last) || state.isBooked(date)) {
        return false;
      }
      if (selectedStart != null && date == selectedStart) return false;
      if (selectedStart != null && date.isAfter(selectedStart)) {
        if (date.isAfter(cubit.latestEnd(selectedStart))) return false;
        final blocked = state.firstBookedAfter(selectedStart, last);
        return blocked == null || date.isBefore(blocked);
      }
      return true;
    }

    final start = cubit.state.startDate;
    final end = cubit.state.endDate;
    final hasRange =
        start != null &&
        end != null &&
        selectable(start, null) &&
        selectable(end, start);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: first,
      lastDate: last,
      initialDateRange: hasRange ? DateTimeRange(start: start, end: end) : null,
      selectableDayPredicate: (day, selectedStart, selectedEnd) =>
          selectable(day, selectedEnd == null ? selectedStart : null),
    );
    if (picked != null) unawaited(cubit.selectRange(picked.start, picked.end));
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CarDetailCubit>();
    final signedIn = context.select<SessionCubit, bool>(
      (session) => session.state.status == SessionStatus.signedIn,
    );
    return BlocBuilder<CarDetailCubit, CarDetailState>(
      builder: (context, state) {
        return CarDetailScreen(
          state: CarDetailViewState(
            today: cubit.today,
            status: switch (state.phase) {
              CarDetailPhase.loading => CarDetailStatus.loading,
              CarDetailPhase.ready => CarDetailStatus.ready,
              CarDetailPhase.notFound => CarDetailStatus.notFound,
              CarDetailPhase.failure => CarDetailStatus.failure,
            },
            car: state.car,
            calendar: state.calendar,
            startDate: state.startDate,
            endDate: state.endDate,
            startError: state.startRequired
                ? CatalogCopy.startDateRequired
                : null,
            endError: state.endRequired ? CatalogCopy.endDateRequired : null,
            rangeError: state.rangeUnavailable
                ? CatalogCopy.carBooked
                : state.availabilityUnverified
                ? CatalogCopy.calendarEmpty
                : null,
            calendarFailed: state.failedMonths.isNotEmpty,
            pricePhase: switch (state.pricePhase) {
              PriceLoadPhase.none => PricePhase.none,
              PriceLoadPhase.loading => PricePhase.loading,
              PriceLoadPhase.ready => PricePhase.ready,
              PriceLoadPhase.failed => PricePhase.failed,
            },
            price: state.price,
            similar: state.similar,
            signedIn: signedIn,
          ),
          onBack: onBack,
          onRetry: () => unawaited(cubit.load()),
          onBrowseCars: onBrowseCars,
          onMonthChange: (month) => unawaited(cubit.changeMonth(month)),
          onPickStart: () => unawaited(_pickRange(context, cubit)),
          onPickEnd: () => unawaited(_pickRange(context, cubit)),
          onLogin: onLogin,
          onRetryCalendar: () => unawaited(cubit.retryCalendar()),
          onRequestRental: () async {
            if (!await cubit.requestRental()) return;
            final start = cubit.state.startDate;
            final end = cubit.state.endDate;
            if (start != null && end != null) {
              onRequestRental(cubit.carId, start, end);
            }
          },
          onOpenSimilar: onOpenCar,
        );
      },
    );
  }
}
