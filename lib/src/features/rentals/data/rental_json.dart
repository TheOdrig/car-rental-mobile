import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_failure.dart';

String formatApiDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

Map<String, dynamic> asJsonMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  throw const RentalUnknownFailure();
}

Rental parseRental(Object? value, bool cleartext) {
  final map = asJsonMap(value);
  final status = RentalStatus.fromApi(_string(map['status']));
  final startDate = _date(map['startDate']);
  final endDate = _date(map['endDate']);
  final createTime = _instant(map['createTime']);
  if (status == null ||
      startDate == null ||
      endDate == null ||
      createTime == null) {
    throw const RentalUnknownFailure();
  }
  final adjustments = map['priceAdjustments'];
  return Rental(
    id: _int(map['id']),
    car: _car(map['carSummary'], cleartext),
    startDate: startDate,
    endDate: endDate,
    days: _int(map['days']),
    dailyPrice: _double(map['dailyPrice']),
    totalPrice: _double(map['totalPrice']),
    currency: _string(map['currency']) ?? (throw const RentalUnknownFailure()),
    status: status,
    createTime: createTime,
    originalPrice: _doubleOrNull(map['originalPrice']),
    totalSavings: _doubleOrNull(map['totalSavings']),
    priceAdjustments: adjustments is List<dynamic>
        ? [
            for (final item in adjustments)
              if (item is Map<String, dynamic>) _adjustment(item),
          ]
        : const [],
    notes: _string(map['notes']),
    approvalNotes: _string(map['approvalNotes']),
    pickupNotes: _string(map['pickupNotes']),
    returnNotes: _string(map['returnNotes']),
    cancellationReason: _string(map['cancellationReason']),
    cancelledBy: CancelledBy.fromApi(_string(map['cancelledBy'])),
    paymentOpensOn: _date(map['paymentOpensOn']),
    paymentStatus: RentalPaymentStatus.fromApi(_string(map['paymentStatus'])),
    paymentDueBy: _instant(map['paymentDueBy']),
    confirmedAt: _instant(map['confirmedAt']),
    pickedUpAt: _instant(map['pickedUpAt']),
    returnedAt: _instant(map['returnedAt']),
  );
}

RentalCar? _car(Object? value, bool cleartext) {
  if (value is! Map<String, dynamic>) return null;
  final id = value['id'];
  final brand = _string(value['brand']);
  final model = _string(value['model']);
  if (id is! num || brand == null || model == null) return null;
  return RentalCar(
    id: id.toInt(),
    brand: brand,
    model: model,
    licensePlate: _string(value['licensePlate']),
    thumbnailUrl: _imageUrl(value['thumbnailUrl'], cleartext),
  );
}

RentalPriceAdjustment _adjustment(Map<String, dynamic> map) {
  return RentalPriceAdjustment(
    code: _string(map['code']) ?? '',
    label: _string(map['label']) ?? '',
    amount: _doubleOrNull(map['amount']) ?? 0,
  );
}

String? _string(Object? value) {
  return value is String && value.isNotEmpty ? value : null;
}

int _int(Object? value) {
  return value is num ? value.toInt() : throw const RentalUnknownFailure();
}

double _double(Object? value) {
  return value is num ? value.toDouble() : throw const RentalUnknownFailure();
}

double? _doubleOrNull(Object? value) => value is num ? value.toDouble() : null;

DateTime? _date(Object? value) {
  if (value is! String) return null;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (match == null) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final date = DateTime(year, month, day);
  if (date.year != year || date.month != month || date.day != day) return null;
  return date;
}

DateTime? _instant(Object? value) {
  return value is String ? DateTime.tryParse(value) : null;
}

String? _imageUrl(Object? value, bool cleartext) {
  final text = _string(value);
  if (text == null) return null;
  final uri = Uri.tryParse(text);
  if (uri == null || !uri.hasAuthority) return null;
  return uri.scheme == 'https' || (cleartext && uri.scheme == 'http')
      ? text
      : null;
}
