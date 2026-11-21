import 'package:meta/meta.dart';

@immutable
class RentalDraft {
  const RentalDraft({
    required this.carId,
    required this.startDate,
    required this.endDate,
    this.notes,
  });

  final int carId;
  final DateTime startDate;
  final DateTime endDate;
  final String? notes;
}
