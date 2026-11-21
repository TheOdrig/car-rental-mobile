import 'package:car_rental_mobile/src/dev_gallery/rental_fixture_data.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('RNT-03 every API RentalStatus value maps to a status', () {
    for (final value in [
      'REQUESTED',
      'CONFIRMED',
      'IN_USE',
      'RETURNED',
      'CANCELLED',
    ]) {
      expect(RentalStatus.fromApi(value), isNotNull, reason: value);
    }
    expect(RentalStatus.values, hasLength(5));
    expect(RentalStatus.fromApi('UNKNOWN'), isNull);
  });

  test('payment and cancelledBy enums map the contract values', () {
    for (final value in [
      'PENDING',
      'AUTHORIZED',
      'CAPTURED',
      'FAILED',
      'REFUNDED',
      'CANCELLED',
    ]) {
      expect(RentalPaymentStatus.fromApi(value), isNotNull, reason: value);
    }
    for (final value in ['CUSTOMER', 'ADMIN', 'SYSTEM']) {
      expect(CancelledBy.fromApi(value), isNotNull, reason: value);
    }
    expect(RentalPaymentStatus.authorized.isSecured, isTrue);
    expect(RentalPaymentStatus.captured.isSecured, isTrue);
    expect(RentalPaymentStatus.pending.isSecured, isFalse);
  });

  test('RNT-04 the app offers Cancel on Requested only (O-07); the API '
      'allows Requested and Confirmed', () {
    expect(canCancelFromApp(RentalStatus.requested), isTrue);
    expect(canCancelFromApp(RentalStatus.confirmed), isFalse);
    expect(apiAllowsCancel(RentalStatus.requested), isTrue);
    expect(apiAllowsCancel(RentalStatus.confirmed), isTrue);
    expect(apiAllowsCancel(RentalStatus.inUse), isFalse);
    expect(apiAllowsCancel(RentalStatus.returned), isFalse);
    expect(apiAllowsCancel(RentalStatus.cancelled), isFalse);
  });

  test('tab counts follow the web rules for the fixture', () {
    final counts = tabCounts(fixtureRentals, rentalFixtureToday);
    expect(counts[RentalTab.all], 9);
    expect(counts[RentalTab.active], 1);
    expect(counts[RentalTab.upcoming], 4);
    expect(counts[RentalTab.completed], 1);
    expect(counts[RentalTab.cancelled], 3);
  });

  test('actions per status and payment state', () {
    final today = rentalFixtureToday;
    expect(actionsFor(rentalRequested, today), [
      RentalAction.view,
      RentalAction.cancel,
    ]);
    expect(actionsFor(rentalConfirmedPayable, today), [
      RentalAction.view,
      RentalAction.pay,
    ]);
    expect(actionsFor(rentalConfirmedAuthorized, today), [RentalAction.view]);
    expect(actionsFor(rentalInUse, today), [RentalAction.view]);
    expect(actionsFor(rentalReturned, today), [RentalAction.bookAgain]);
    expect(actionsFor(rentalCancelledBySystem, today), isEmpty);
  });

  test('the payment window opens on its date', () {
    final today = rentalFixtureToday;
    expect(isPaymentWindowOpen(DateTime(2027, 3, 10), today), isTrue);
    expect(isPaymentWindowOpen(DateTime(2027, 3, 11), today), isFalse);
    expect(isPaymentWindowOpen(null, today), isTrue);
  });

  test('RNT-03 formatting of reference, days and date time', () {
    expect(rentalReference(7), 'CR-000007');
    expect(rentalReference(1042), 'CR-001042');
    expect(formatDays(1), '1 day');
    expect(formatDays(4), '4 days');
    expect(
      formatDateTime(DateTime(2027, 3, 9, 14, 32)),
      'Mar 9, 2027, 2:32 PM',
    );
    expect(formatDateTime(DateTime(2027, 3, 9, 0, 5)), 'Mar 9, 2027, 12:05 AM');
    expect(formatDateTime(DateTime(2027, 3, 9, 12)), 'Mar 9, 2027, 12:00 PM');
  });

  test('the rounded daily rate note shows only when the sum is off', () {
    expect(dailyRateIsRounded(rentalRequested), isFalse);
    expect(
      dailyRateIsRounded(
        Rental(
          id: 1,
          startDate: DateTime(2027, 3, 12),
          endDate: DateTime(2027, 3, 14),
          days: 3,
          dailyPrice: 33.33,
          totalPrice: 100,
          currency: 'USD',
          status: RentalStatus.requested,
          createTime: DateTime(2027, 3, 9),
          originalPrice: 100,
        ),
      ),
      isTrue,
    );
  });
}
