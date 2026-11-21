import 'dart:async';

import 'package:car_rental_mobile/src/features/catalog/domain/availability_calendar.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/calendar_dates.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_detail.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/catalog_failure.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/catalog_repository.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/price_preview.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/similar_car.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum CarDetailPhase { loading, ready, notFound, failure }

enum PriceLoadPhase { none, loading, ready, failed }

const calendarMonthsAhead = 3;

final class CarDetailState {
  const CarDetailState({
    this.phase = CarDetailPhase.loading,
    this.car,
    this.calendars = const {},
    this.month,
    this.similar = const [],
    this.startDate,
    this.endDate,
    this.startRequired = false,
    this.endRequired = false,
    this.rangeUnavailable = false,
    this.pricePhase = PriceLoadPhase.none,
    this.price,
  });

  final CarDetailPhase phase;
  final CarDetail? car;
  final Map<String, AvailabilityCalendar> calendars;
  final String? month;
  final List<SimilarCar> similar;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool startRequired;
  final bool endRequired;
  final bool rangeUnavailable;
  final PriceLoadPhase pricePhase;
  final PricePreview? price;

  AvailabilityCalendar? get calendar => month == null ? null : calendars[month];

  bool isBooked(DateTime day) {
    final calendar = calendars[apiMonth(day)];
    if (calendar == null) return false;
    if (calendar.carBlocked) return true;
    for (final entry in calendar.days) {
      if (entry.date == day) return !entry.available;
    }
    return false;
  }

  DateTime? firstBookedAfter(DateTime start, DateTime limit) {
    for (
      var day = start.add(const Duration(days: 1));
      !day.isAfter(limit);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      if (isBooked(day)) return day;
    }
    return null;
  }

  CarDetailState copyWith({
    CarDetailPhase? phase,
    CarDetail? car,
    Map<String, AvailabilityCalendar>? calendars,
    String? month,
    List<SimilarCar>? similar,
    bool? startRequired,
    bool? endRequired,
    bool? rangeUnavailable,
    PriceLoadPhase? pricePhase,
    PricePreview? price,
    bool clearPrice = false,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return CarDetailState(
      phase: phase ?? this.phase,
      car: car ?? this.car,
      calendars: calendars ?? this.calendars,
      month: month ?? this.month,
      similar: similar ?? this.similar,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      startRequired: startRequired ?? this.startRequired,
      endRequired: endRequired ?? this.endRequired,
      rangeUnavailable: rangeUnavailable ?? this.rangeUnavailable,
      pricePhase: pricePhase ?? this.pricePhase,
      price: clearPrice ? null : price ?? this.price,
    );
  }
}

class CarDetailCubit extends Cubit<CarDetailState> {
  CarDetailCubit({
    required this._repository,
    required this.carId,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const CarDetailState());

  final CatalogRepository _repository;
  final int carId;
  final DateTime Function() _clock;
  final Map<String, Future<AvailabilityCalendar?>> _inFlightMonths = {};
  int _rangeToken = 0;
  int _monthToken = 0;

  DateTime get today => dayOnly(_clock());

  DateTime get firstSelectable => today;

  DateTime get lastSelectable {
    final now = today;
    return DateTime(now.year, now.month + calendarMonthsAhead + 1, 0);
  }

  String get _currentMonth => apiMonth(today);

  Future<void> load() async {
    emit(const CarDetailState());
    final CarDetail car;
    try {
      car = await _repository.car(carId);
    } on CatalogNotFoundFailure {
      if (!isClosed) emit(const CarDetailState(phase: CarDetailPhase.notFound));
      return;
    } on Object {
      if (!isClosed) emit(const CarDetailState(phase: CarDetailPhase.failure));
      return;
    }
    if (isClosed) return;
    final month = _currentMonth;
    final results = await Future.wait<Object?>([
      _loadMonth(month),
      _loadSimilar(),
    ]);
    if (isClosed) return;
    final calendar = results[0] as AvailabilityCalendar?;
    emit(
      CarDetailState(
        phase: CarDetailPhase.ready,
        car: car,
        month: month,
        calendars: {month: ?calendar},
        similar: results[1]! as List<SimilarCar>,
      ),
    );
    unawaited(_prefetchWindow());
  }

  Future<void> changeMonth(String month) async {
    if (state.phase != CarDetailPhase.ready || month == state.month) return;
    final now = today;
    final first = DateTime(now.year, now.month);
    final last = DateTime(now.year, now.month + calendarMonthsAhead);
    final parsed = parseApiDate('$month-01');
    if (parsed == null || parsed.isBefore(first) || parsed.isAfter(last)) {
      return;
    }
    final token = ++_monthToken;
    if (!state.calendars.containsKey(month)) {
      await _loadMonth(month);
      if (isClosed || token != _monthToken) return;
      if (!state.calendars.containsKey(month)) return;
    }
    emit(state.copyWith(month: month));
  }

  Future<void> selectRange(DateTime start, DateTime end) async {
    final car = state.car;
    if (state.phase != CarDetailPhase.ready || car == null) return;
    final from = dayOnly(start);
    final to = dayOnly(end);
    if (to.isBefore(from) || from.isBefore(today)) return;
    final token = ++_rangeToken;
    emit(
      state.copyWith(
        startDate: from,
        endDate: to,
        startRequired: false,
        endRequired: false,
        rangeUnavailable: false,
        pricePhase: PriceLoadPhase.none,
        clearPrice: true,
      ),
    );
    await Future.wait([
      for (final month in _monthsBetween(from, to)) _loadMonth(month),
    ]);
    if (isClosed || token != _rangeToken) return;
    if (_rangeHasBookedDay(from, to)) {
      emit(state.copyWith(rangeUnavailable: true));
      return;
    }
    if (!car.isAvailable) return;
    emit(state.copyWith(pricePhase: PriceLoadPhase.loading));
    try {
      final preview = await _repository.pricePreview(
        carId: carId,
        start: from,
        end: to,
      );
      if (isClosed || token != _rangeToken) return;
      emit(state.copyWith(pricePhase: PriceLoadPhase.ready, price: preview));
    } on Object {
      if (isClosed || token != _rangeToken) return;
      emit(
        state.copyWith(
          pricePhase: PriceLoadPhase.failed,
          price: _fallbackPrice(car, from, to),
        ),
      );
    }
  }

  bool requestRental() {
    final missingStart = state.startDate == null;
    final missingEnd = state.endDate == null;
    if (missingStart || missingEnd) {
      emit(
        state.copyWith(startRequired: missingStart, endRequired: missingEnd),
      );
      return false;
    }
    return !state.rangeUnavailable;
  }

  Future<AvailabilityCalendar?> _loadMonth(String month) {
    final cached = state.calendars[month];
    if (cached != null) return Future.value(cached);
    return _inFlightMonths[month] ??= _fetchMonth(month);
  }

  Future<AvailabilityCalendar?> _fetchMonth(String month) async {
    try {
      final calendar = await _repository.calendar(carId, month);
      if (!isClosed && state.phase == CarDetailPhase.ready) {
        emit(state.copyWith(calendars: {...state.calendars, month: calendar}));
      }
      return calendar;
    } on Object {
      return null;
    } finally {
      unawaited(_inFlightMonths.remove(month));
    }
  }

  Future<List<SimilarCar>> _loadSimilar() async {
    try {
      return await _repository.similarCars(carId);
    } on Object {
      return const [];
    }
  }

  Future<void> _prefetchWindow() async {
    final now = today;
    await Future.wait([
      for (var i = 1; i <= calendarMonthsAhead; i++)
        _loadMonth(apiMonth(DateTime(now.year, now.month + i))),
    ]);
  }

  bool _rangeHasBookedDay(DateTime from, DateTime to) {
    for (
      var day = from;
      !day.isAfter(to);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      if (state.isBooked(day)) return true;
    }
    return false;
  }

  List<String> _monthsBetween(DateTime from, DateTime to) {
    final months = <String>[];
    for (
      var month = DateTime(from.year, from.month);
      !month.isAfter(to);
      month = DateTime(month.year, month.month + 1)
    ) {
      months.add(apiMonth(month));
    }
    return months;
  }

  PricePreview _fallbackPrice(CarDetail car, DateTime from, DateTime to) {
    final days =
        DateTime.utc(
          to.year,
          to.month,
          to.day,
        ).difference(DateTime.utc(from.year, from.month, from.day)).inDays +
        1;
    final total = car.price * days;
    return PricePreview(
      basePrice: car.price,
      baseTotalPrice: total,
      finalPrice: total,
      effectiveDailyPrice: car.price,
      totalSavings: 0,
      combinedMultiplier: 1,
      rentalDays: days,
    );
  }
}
