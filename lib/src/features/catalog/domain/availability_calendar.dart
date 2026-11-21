import 'package:flutter/foundation.dart';

@immutable
class DayAvailability {
  const DayAvailability({required this.date, required this.available});

  final DateTime date;
  final bool available;
}

@immutable
class AvailabilityCalendar {
  const AvailabilityCalendar({
    required this.carId,
    required this.carName,
    required this.month,
    required this.carBlocked,
    required this.days,
    this.blockReason,
  });

  final int carId;
  final String carName;
  final String month;
  final bool carBlocked;
  final String? blockReason;
  final List<DayAvailability> days;
}
