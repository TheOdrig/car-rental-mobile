import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_draft.dart';

const maxOpenRequests = 3;
const maxRentalDays = 30;
const maxLeadDays = 180;
const requestNotesMaxLength = 1000;

enum RentalTab {
  all('All'),
  active('Active'),
  upcoming('Upcoming'),
  completed('Completed'),
  cancelled('Cancelled');

  const RentalTab(this.label);

  final String label;
}

enum RentalAction {
  view('View Details'),
  pay('Pay Now'),
  bookAgain('Book Again'),
  cancel('Cancel');

  const RentalAction(this.label);

  final String label;
}

DateTime dayOf(DateTime value) => DateTime(value.year, value.month, value.day);

bool canCancelFromApp(RentalStatus status) => status == RentalStatus.requested;

enum CancelPaymentOutcome { none, unpaid, authorized, captured }

CancelPaymentOutcome cancelOutcomeFor(
  RentalStatus status,
  RentalPaymentStatus? payment,
) {
  if (status != RentalStatus.confirmed) return CancelPaymentOutcome.none;
  return switch (payment) {
    RentalPaymentStatus.authorized => CancelPaymentOutcome.authorized,
    RentalPaymentStatus.captured => CancelPaymentOutcome.captured,
    RentalPaymentStatus.refunded => CancelPaymentOutcome.none,
    _ => CancelPaymentOutcome.unpaid,
  };
}

bool apiAllowsCancel(RentalStatus status) =>
    status == RentalStatus.requested || status == RentalStatus.confirmed;

bool isUpcoming(Rental rental, DateTime today) {
  if (rental.status != RentalStatus.confirmed &&
      rental.status != RentalStatus.requested) {
    return false;
  }
  return !dayOf(rental.startDate).isBefore(dayOf(today));
}

List<Rental> rentalsForTab(
  List<Rental> rentals,
  RentalTab tab,
  DateTime today,
) {
  return switch (tab) {
    RentalTab.all => rentals,
    RentalTab.active =>
      rentals.where((r) => r.status == RentalStatus.inUse).toList(),
    RentalTab.upcoming => rentals.where((r) => isUpcoming(r, today)).toList(),
    RentalTab.completed =>
      rentals.where((r) => r.status == RentalStatus.returned).toList(),
    RentalTab.cancelled =>
      rentals.where((r) => r.status == RentalStatus.cancelled).toList(),
  };
}

Map<RentalTab, int> tabCounts(List<Rental> rentals, DateTime today) {
  return {
    for (final tab in RentalTab.values)
      tab: rentalsForTab(rentals, tab, today).length,
  };
}

bool isPaymentWindowOpen(DateTime? opensOn, DateTime today) {
  if (opensOn == null) return true;
  return !dayOf(today).isBefore(dayOf(opensOn));
}

List<RentalAction> actionsFor(Rental rental, DateTime today) {
  final base = switch (rental.status) {
    RentalStatus.inUse => [RentalAction.view],
    RentalStatus.confirmed => [RentalAction.view, RentalAction.pay],
    RentalStatus.returned => [RentalAction.bookAgain],
    RentalStatus.requested => [RentalAction.view, RentalAction.cancel],
    RentalStatus.cancelled => <RentalAction>[],
  };
  if (rental.isPaymentSecured) {
    return base.where((a) => a != RentalAction.pay).toList();
  }
  return base;
}

double rentalSubtotal(Rental rental) {
  return rental.originalPrice ?? rental.totalPrice + (rental.totalSavings ?? 0);
}

double baseDailyRate(Rental rental) {
  final days = rental.days <= 0 ? 1 : rental.days;
  return (rentalSubtotal(rental) / days * 100).round() / 100;
}

bool dailyRateIsRounded(Rental rental) {
  return (baseDailyRate(rental) * rental.days - rentalSubtotal(rental)).abs() >=
      0.005;
}

const reconcileClockTolerance = Duration(minutes: 10);

Rental? findCreatedRental(
  List<Rental> rentals,
  RentalDraft draft,
  DateTime sentAt,
) {
  final earliest = sentAt.subtract(reconcileClockTolerance);
  for (final rental in rentals) {
    if (rental.status == RentalStatus.cancelled) continue;
    if (rental.car?.id != draft.carId) continue;
    if (dayOf(rental.startDate) != dayOf(draft.startDate)) continue;
    if (dayOf(rental.endDate) != dayOf(draft.endDate)) continue;
    if (rental.createTime.isBefore(earliest)) continue;
    return rental;
  }
  return null;
}
