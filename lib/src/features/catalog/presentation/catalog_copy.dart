import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_status.dart';

abstract final class CatalogCopy {
  static const listTitle = 'Browse Cars';
  static const listLoading = 'Loading available cars...';
  static String listCount(int total) => '$total cars available for rent';
  static String showing(int shown, int total) =>
      'Showing $shown of $total cars';
  static const filtersButton = 'Filters';
  static const filtersActive = 'Active';
  static const clearAll = 'Clear all';
  static const sortCars = 'Sort cars';
  static const sortRecommended = 'Recommended';
  static const sortPriceAsc = 'Price: Low to High';
  static const sortPriceDesc = 'Price: High to Low';
  static const sortNameAsc = 'Name: A to Z';
  static const emptyTitle = 'No cars found';
  static const emptyDescription =
      'Try adjusting your search or filter criteria.';
  static const errorTitle = 'Failed to load cars';
  static const errorDescription =
      'Something went wrong while loading the car listings.';
  static const tryAgain = 'Try Again';
  static const perDay = '/day';
  static const fuelType = 'Fuel Type';
  static const transmission = 'Transmission';
  static const seats = 'Seats';

  static String carImageAlt(String brand, String model, int year) =>
      '$brand $model $year - Car available for rent';

  static String filterChipLabel(CarFilterKey key) => switch (key) {
    CarFilterKey.brand => 'Brand',
    CarFilterKey.bodyType => 'Type',
    CarFilterKey.fuelType => 'Fuel',
    CarFilterKey.transmissionType => 'Transmission',
  };

  static String removeFilter(CarFilterKey key) =>
      'Remove ${filterChipLabel(key)} filter';

  static const filtersTitle = 'Filters';
  static const resetAll = 'Reset All';
  static const brandSection = 'Brand';
  static const bodyTypeSection = 'Body Type';
  static const transmissionSection = 'Transmission';
  static const fuelTypeSection = 'Fuel Type';
  static const applyFilters = 'Apply Filters';
  static const optionsFailed = 'Filter options could not be loaded.';
  static const optionsEmpty = 'No options available.';

  static const availabilityTitle = 'Availability';
  static const legendAvailable = 'Available';
  static const legendBooked = 'Booked';
  static const legendPast = 'Past';
  static const previousMonth = 'Previous month';
  static const nextMonth = 'Next month';
  static const calendarLimit =
      'Calendar is limited to the current month + 3 months ahead.';
  static const calendarEmpty = 'Availability data not available for this month';
  static const weekdayInitials = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  static const specificationsTitle = 'Specifications';
  static const specFuel = 'Fuel';
  static const specTransmission = 'Transmission';
  static const specSeats = 'Seats';
  static const specMileage = 'Mileage';
  static const specColor = 'Color';
  static const specYear = 'Year';
  static const descriptionTitle = 'Description';

  static const bookTitle = 'Book This Car';
  static const loginToBookPrompt = 'Please log in to book this car';
  static const loginToBook = 'Log In to Book';
  static const requestRental = 'Request Rental';
  static const requestNote =
      'You review the request next. An administrator approves it, and payment '
      'comes after approval.';
  static const startDate = 'Start Date';
  static const endDate = 'End Date';
  static const selectDate = 'Select date';
  static const startDateRequired = 'Start date is required';
  static const endDateRequired = 'End date is required';
  static const carBooked =
      'This car is no longer available for the selected dates. Please choose '
      'different dates or another car.';

  static String rentalLine(int days) =>
      'Car Rental ($days ${days == 1 ? 'day' : 'days'})';
  static const priceAdjustments = 'Price adjustments';
  static const estimatedTotal = 'Estimated total';
  static String save(String amount) => 'Save $amount';
  static String chargedIn(String currency) =>
      'Charged in $currency. Estimated, final price on review.';
  static String chargedInFallback(String currency) =>
      'Charged in $currency. The pricing service is unavailable, so this is '
      'calculated from the daily rate. The final price is set when your '
      'request is reviewed.';

  static const similarTitle = 'Similar Vehicles';
  static const similarSection = 'Similar vehicles';
  static String similarImageAlt(String brand, String model, int year) =>
      '$brand $model $year - Available for rent';

  static const notFoundTitle = 'Car Not Found';
  static const notFoundDescription =
      "The car you're looking for doesn't exist or has been removed.";
  static const browseAllCars = 'Browse All Cars';
  static const detailErrorTitle = 'Failed to load car';
  static const detailErrorDescription =
      'Something went wrong while loading this car.';
  static const detailTryAgain = 'Try again';

  static String statusMessage(CarStatus? status) => switch (status) {
    CarStatus.maintenance =>
      'This car is in maintenance and cannot be booked right now.',
    CarStatus.damaged =>
      'This car is being repaired and cannot be booked right now.',
    CarStatus.inspection =>
      'This car is being inspected and cannot be booked right now.',
    _ => 'This car is not available for booking right now.',
  };

  static String blockReasonMessage(String? raw) {
    if (raw == null || raw.isEmpty) return statusMessage(null);
    final match = RegExp(
      r'status is:?\s*([A-Za-z]+)',
      caseSensitive: false,
    ).firstMatch(raw);
    if (match != null) {
      return statusMessage(CarStatus.fromApi(match.group(1)!.toUpperCase()));
    }
    final lower = raw.toLowerCase();
    if (lower.contains('maintenance')) {
      return statusMessage(CarStatus.maintenance);
    }
    if (lower.contains('damaged')) return statusMessage(CarStatus.damaged);
    if (lower.contains('inspection')) {
      return statusMessage(CarStatus.inspection);
    }
    if (lower.contains('rented')) return 'This car is currently rented out.';
    if (lower.contains('reserved')) return 'This car is currently reserved.';
    return statusMessage(null);
  }
}

abstract final class CatalogProposedCopy {
  static const searchHint = 'Search cars';
  static const maxDaysHint = 'Rentals can be up to 30 days.';
}
