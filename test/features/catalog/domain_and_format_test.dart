import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_status.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_copy.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatMoney keeps the API currency (D-11)', () {
    test('symbols, grouping and decimals', () {
      expect(formatMoney(52, 'USD'), r'$52.00');
      expect(formatMoney(48.5, 'EUR'), '€48.50');
      expect(formatMoney(2450, 'TRY'), '₺2,450.00');
      expect(formatMoney(1234567.891, 'GBP'), '£1,234,567.89');
      expect(formatMoney(15000, 'JPY'), '¥15,000');
      expect(formatMoney(0.5, 'CHF'), 'CHF 0.50');
      expect(formatMoney(0, 'USD'), r'$0.00');
    });
  });

  test('dates and numbers', () {
    expect(formatDate(DateTime(2027, 3, 4)), 'Mar 4, 2027');
    expect(formatMonthYear(DateTime(2027, 12)), 'December 2027');
    expect(dateKey(DateTime(2027, 3, 4)), '2027-03-04');
    expect(formatNumber(1234567), '1,234,567');
    expect(formatNumber(12), '12');
  });

  group('filter selection', () {
    test('only non-empty values are active, one value per key', () {
      const empty = CarFilterSelection();
      expect(empty.isActive, isFalse);
      final picked = empty
          .withValue(CarFilterKey.bodyType, 'SUV')
          .withValue(CarFilterKey.fuelType, '');
      expect(picked.active.map((e) => e.key), [CarFilterKey.bodyType]);
      expect(picked.withValue(CarFilterKey.bodyType, null).isActive, isFalse);
      expect(
        picked == const CarFilterSelection(bodyType: 'SUV', fuelType: ''),
        isTrue,
      );
    });
  });

  group('car status messages as on the web', () {
    test('statuses', () {
      expect(CarStatus.fromApi('DAMAGED'), CarStatus.damaged);
      expect(CarStatus.fromApi('x'), isNull);
      expect(
        CatalogCopy.statusMessage(CarStatus.inspection),
        'This car is being inspected and cannot be booked right now.',
      );
    });

    test('block reasons are made friendly', () {
      expect(
        CatalogCopy.blockReasonMessage('Car status is: MAINTENANCE'),
        'This car is in maintenance and cannot be booked right now.',
      );
      expect(
        CatalogCopy.blockReasonMessage('the car is rented'),
        'This car is currently rented out.',
      );
      expect(
        CatalogCopy.blockReasonMessage(null),
        'This car is not available for booking right now.',
      );
      expect(
        CatalogCopy.blockReasonMessage('something else'),
        'This car is not available for booking right now.',
      );
    });

    test('rental line pluralises', () {
      expect(CatalogCopy.rentalLine(1), 'Car Rental (1 day)');
      expect(CatalogCopy.rentalLine(4), 'Car Rental (4 days)');
    });
  });
}
