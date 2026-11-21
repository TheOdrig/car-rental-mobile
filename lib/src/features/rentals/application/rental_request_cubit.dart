import 'dart:async';

import 'package:car_rental_mobile/src/features/catalog/domain/car_detail.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/catalog_failure.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/catalog_repository.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/price_preview.dart';
import 'package:car_rental_mobile/src/features/rentals/application/rentals_changes.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_draft.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_failure.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_repository.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum RentalRequestPhase {
  loading,
  loadFailed,
  carNotFound,
  missingDates,
  invalidDates,
  ready,
}

enum RentalPricePhase { loading, ready, failed }

enum RentalSubmitStep { idle, submitting, success, uncertain }

enum DateIssue { startInPast, endBeforeStart, tooLong, tooFarAhead }

final class RentalRequestState {
  const RentalRequestState({
    this.phase = RentalRequestPhase.loading,
    this.car,
    this.startDate,
    this.endDate,
    this.dateIssue,
    this.pricePhase = RentalPricePhase.loading,
    this.price,
    this.notes = '',
    this.submit = RentalSubmitStep.idle,
    this.failure,
    this.createdRental,
  });

  final RentalRequestPhase phase;
  final CarDetail? car;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateIssue? dateIssue;
  final RentalPricePhase pricePhase;
  final PricePreview? price;
  final String notes;
  final RentalSubmitStep submit;
  final RentalFailure? failure;
  final Rental? createdRental;

  bool get isBlocked =>
      failure is RentalDatesUnavailableFailure ||
      failure is RentalCarUnavailableFailure ||
      (car != null && !car!.isAvailable);

  bool get canSubmit =>
      phase == RentalRequestPhase.ready &&
      submit == RentalSubmitStep.idle &&
      pricePhase != RentalPricePhase.loading &&
      !isBlocked;

  RentalRequestState copyWith({
    RentalRequestPhase? phase,
    CarDetail? car,
    DateTime? startDate,
    DateTime? endDate,
    DateIssue? dateIssue,
    RentalPricePhase? pricePhase,
    PricePreview? price,
    bool clearPrice = false,
    String? notes,
    RentalSubmitStep? submit,
    RentalFailure? failure,
    bool clearFailure = false,
    Rental? createdRental,
  }) {
    return RentalRequestState(
      phase: phase ?? this.phase,
      car: car ?? this.car,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      dateIssue: dateIssue ?? this.dateIssue,
      pricePhase: pricePhase ?? this.pricePhase,
      price: clearPrice ? null : price ?? this.price,
      notes: notes ?? this.notes,
      submit: submit ?? this.submit,
      failure: clearFailure ? null : failure ?? this.failure,
      createdRental: createdRental ?? this.createdRental,
    );
  }
}

class RentalRequestCubit extends Cubit<RentalRequestState> {
  RentalRequestCubit({
    required this._catalog,
    required this._rentals,
    required this._changes,
    required this.carId,
    required this._start,
    required this._end,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const RentalRequestState());

  final CatalogRepository _catalog;
  final RentalRepository _rentals;
  final RentalsChanges _changes;
  final int carId;
  final DateTime? _start;
  final DateTime? _end;
  final DateTime Function() _clock;
  DateTime? _sentAt;
  RentalDraft? _sentDraft;
  bool _reconciling = false;
  int _loadToken = 0;

  DateTime get today {
    final now = _clock().toUtc();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> load() async {
    final token = ++_loadToken;
    final start = _start;
    final end = _end;
    if (start == null || end == null) {
      emit(const RentalRequestState(phase: RentalRequestPhase.missingDates));
      return;
    }
    final issue = _issueFor(start, end);
    if (issue != null) {
      emit(
        RentalRequestState(
          phase: RentalRequestPhase.invalidDates,
          startDate: start,
          endDate: end,
          dateIssue: issue,
        ),
      );
      return;
    }
    final notes = state.notes;
    emit(RentalRequestState(startDate: start, endDate: end, notes: notes));
    final CarDetail car;
    try {
      car = await _catalog.car(carId);
    } on CatalogNotFoundFailure {
      if (isClosed || token != _loadToken) return;
      emit(
        RentalRequestState(
          phase: RentalRequestPhase.carNotFound,
          startDate: start,
          endDate: end,
        ),
      );
      return;
    } on Object {
      if (isClosed || token != _loadToken) return;
      emit(
        RentalRequestState(
          phase: RentalRequestPhase.loadFailed,
          startDate: start,
          endDate: end,
        ),
      );
      return;
    }
    if (isClosed || token != _loadToken) return;
    emit(
      RentalRequestState(
        phase: RentalRequestPhase.ready,
        car: car,
        startDate: start,
        endDate: end,
        notes: notes,
        pricePhase: RentalPricePhase.loading,
      ),
    );
    await _loadPrice(car, start, end, token);
  }

  void setNotes(String value) {
    if (state.submit != RentalSubmitStep.idle) return;
    emit(state.copyWith(notes: value));
  }

  Future<void> submit() async {
    final car = state.car;
    final start = state.startDate;
    final end = state.endDate;
    if (!state.canSubmit || car == null || start == null || end == null) {
      return;
    }
    final draft = RentalDraft(
      carId: car.id,
      startDate: start,
      endDate: end,
      notes: state.notes,
    );
    _sentDraft = draft;
    _sentAt = _clock();
    emit(
      state.copyWith(submit: RentalSubmitStep.submitting, clearFailure: true),
    );
    try {
      final rental = await _rentals.requestRental(draft);
      _changes.notify();
      if (isClosed) return;
      emit(
        state.copyWith(submit: RentalSubmitStep.success, createdRental: rental),
      );
    } on RentalUncertainFailure {
      if (isClosed) return;
      emit(state.copyWith(submit: RentalSubmitStep.uncertain));
      await reconcile();
    } on RentalFailure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(submit: RentalSubmitStep.idle, failure: failure));
    } on Object {
      if (isClosed) return;
      emit(
        state.copyWith(
          submit: RentalSubmitStep.idle,
          failure: const RentalUnknownFailure(),
        ),
      );
    }
  }

  Future<void> reconcile() async {
    final draft = _sentDraft;
    final sentAt = _sentAt;
    if (state.submit != RentalSubmitStep.uncertain ||
        draft == null ||
        sentAt == null ||
        _reconciling) {
      return;
    }
    _reconciling = true;
    try {
      final rentals = await _rentals.myRentals();
      final match = findCreatedRental(rentals, draft, sentAt);
      if (match == null) return;
      _changes.notify();
      if (isClosed) return;
      emit(
        state.copyWith(submit: RentalSubmitStep.success, createdRental: match),
      );
    } on Object {
      return;
    } finally {
      _reconciling = false;
    }
  }

  Future<void> _loadPrice(
    CarDetail car,
    DateTime start,
    DateTime end,
    int token,
  ) async {
    try {
      final preview = await _catalog.pricePreview(
        carId: car.id,
        start: start,
        end: end,
      );
      if (isClosed || token != _loadToken) return;
      emit(state.copyWith(pricePhase: RentalPricePhase.ready, price: preview));
    } on CatalogValidationFailure {
      if (isClosed || token != _loadToken) return;
      emit(
        state.copyWith(
          pricePhase: RentalPricePhase.failed,
          clearPrice: true,
          failure: const RentalDatesUnavailableFailure(),
        ),
      );
    } on Object {
      if (isClosed || token != _loadToken) return;
      emit(
        state.copyWith(
          pricePhase: RentalPricePhase.failed,
          price: _fallbackPrice(car, start, end),
        ),
      );
    }
  }

  DateIssue? _issueFor(DateTime start, DateTime end) {
    final first = dayOf(start);
    final last = dayOf(end);
    final now = today;
    if (first.isBefore(now)) return DateIssue.startInPast;
    if (!last.isAfter(first)) return DateIssue.endBeforeStart;
    if (_inclusiveDays(first, last) > maxRentalDays) return DateIssue.tooLong;
    if (first.isAfter(DateTime(now.year, now.month, now.day + maxLeadDays))) {
      return DateIssue.tooFarAhead;
    }
    return null;
  }

  int _inclusiveDays(DateTime from, DateTime to) {
    return DateTime.utc(
          to.year,
          to.month,
          to.day,
        ).difference(DateTime.utc(from.year, from.month, from.day)).inDays +
        1;
  }

  PricePreview _fallbackPrice(CarDetail car, DateTime from, DateTime to) {
    final days = _inclusiveDays(from, to);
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

final class RentalRequestArgs {
  const RentalRequestArgs({required this.carId, this.start, this.end});

  final int carId;
  final DateTime? start;
  final DateTime? end;
}
