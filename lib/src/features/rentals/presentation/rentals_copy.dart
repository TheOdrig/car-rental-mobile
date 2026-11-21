import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';

abstract final class RentalsCopy {
  static const checkoutTitle = 'Checkout';
  static const howTitle = 'How this works';
  static const howSteps = [
    'You send a rental request for the dates shown here.',
    'An administrator reviews it and approves or rejects it.',
    'Payment comes after approval, from your rental page.',
  ];
  static const notesTitle = 'Notes for the administrator';
  static const notesOptional = 'Optional';
  static const notesHint =
      'Anything the administrator should know about this request';
  static const notesHelp =
      'The administrator sees this note with your request, and it stays on '
      'your rental page.';
  static String notesCounter(int length) => '$length/$requestNotesMaxLength';
  static const requestRental = 'Request Rental';
  static const processing = 'Processing...';
  static const noPaymentNote =
      'No payment now: an administrator reviews your request and payment '
      'comes after approval (Stripe test mode demo)';

  static const missingTitle = 'Missing Booking Information';
  static const missingDescription =
      'Please select a car and dates to proceed with checkout.';
  static const browseCars = 'Browse Cars';
  static const invalidDatesTitle = 'Invalid Rental Dates';
  static const chooseDifferentDates = 'Choose Different Dates';
  static const carLoadErrorTitle = 'Could not load the car';
  static const carLoadErrorMessage =
      'The selected car could not be loaded. Check your connection and try '
      'again.';
  static const tryAgain = 'Try again';
  static const carNotFoundTitle = 'Car Not Found';
  static const carNotFoundMessage = 'The selected car could not be loaded.';

  static const startInPast = 'Start date cannot be in the past';
  static const carBooked =
      'This car is no longer available for the selected dates. Please choose '
      'different dates or another car.';
  static String openRequestLimit(int limit) =>
      'You already have $limit open rental requests. Cancel one or wait for '
      'approval before requesting another.';
  static String tooLong(int days) =>
      'Rentals can last at most $days days. Please shorten your rental '
      'period.';
  static String tooFarAhead(int days) =>
      'You can only book up to $days days ahead. Please pick an earlier '
      'start date.';
  static const endBeforeStart = 'The end date must be after the start date.';
  static String rateLimited(int seconds) =>
      'Too many attempts. Please try again in $seconds '
      'second${seconds == 1 ? '' : 's'}.';

  static const rateLimitedGeneric =
      'Too many attempts. Please wait a moment and try again.';

  static const successTitle = 'Booking requested';
  static const successSubtitle =
      'Your rental request has been submitted and is waiting for '
      'confirmation.';
  static const bookingReference = 'Booking Reference';
  static const bookingDetails = 'Booking Details';
  static const vehicle = 'Vehicle';
  static const rentalPeriod = 'Rental Period';
  static const whatsNext = "What's Next?";
  static const nextReview =
      'An administrator reviews your request. Once it is confirmed, pay for '
      'it from your rental page. Payments run in Stripe test mode: this is a '
      'demo.';
  static const nextCardHold =
      'Your card is held when you pay and charged at pickup. Bring your '
      "booking reference and a valid driver's license.";
  static const viewBookingDetails = 'View Booking Details';
  static const returnToHome = 'Return to Home';

  static const rentalsTitle = 'My Rentals';
  static const rentalsDescription = 'View and manage your rental history';
  static const totalRentals = 'Total Rentals';
  static const activeTrips = 'Active Trips';
  static const listErrorTitle = 'Failed to load rentals';
  static const listErrorMessage =
      'Your rentals could not be loaded. Check your connection and try '
      'again.';

  static String emptyTitle(RentalTab tab) => switch (tab) {
    RentalTab.all => 'No rentals yet',
    RentalTab.active => 'No active trips',
    RentalTab.upcoming => 'No upcoming trips',
    RentalTab.completed => 'No completed trips',
    RentalTab.cancelled => 'No cancelled trips',
  };

  static String emptyDescription(RentalTab tab) => switch (tab) {
    RentalTab.all =>
      "You haven't made any rental requests. Browse our cars and book your "
          'first rental!',
    RentalTab.active => "You don't have any active rentals at the moment.",
    RentalTab.upcoming => 'You have no upcoming reservations scheduled.',
    RentalTab.completed => "You haven't completed any rentals yet.",
    RentalTab.cancelled => 'None of your rentals were cancelled.',
  };

  static String statusLabel(RentalStatus status) => switch (status) {
    RentalStatus.requested => 'Requested',
    RentalStatus.confirmed => 'Confirmed',
    RentalStatus.inUse => 'In use',
    RentalStatus.returned => 'Returned',
    RentalStatus.cancelled => 'Cancelled',
  };

  static String cancelledBy(CancelledBy? by) => switch (by) {
    CancelledBy.customer => 'Cancelled by you',
    CancelledBy.admin => 'Cancelled by our team',
    CancelledBy.system => 'Cancelled automatically (payment not completed)',
    null => 'Cancelled',
  };

  static String reason(String text) => 'Reason: $text';
  static const paymentAuthorized = 'Payment authorized';
  static const paymentPaid = 'Paid';
  static String payBy(String dateTime) => 'Pay by $dateTime';
  static String paymentOpensOn(String date) => 'Payment opens on $date';

  static const cancelListTitle = 'Cancel Rental Reservation?';
  static const cancelListDescription =
      'Are you sure you want to cancel this rental? This action cannot be '
      'undone.';
  static const cancelVehicle = 'Vehicle:';
  static const cancelDates = 'Dates:';
  static const cancelTotal = 'Total:';
  static const keepRental = 'Keep Rental';
  static const cancelListConfirm = 'Yes, Cancel Rental';

  static const rentalsLabel = 'Rentals';
  static const rentalPrefix = 'Rental';
  static String bookedOn(String at) => 'Booked on $at';
  static const cancelAction = 'Cancel';
  static const cancelDetailTitle = 'Cancel Rental';
  static const cancelDetailDescription =
      'Are you sure you want to cancel this rental request? This action '
      'cannot be undone.';
  static const cancelDetailConfirm = 'Cancel Rental';
  static const cancelling = 'Cancelling...';
  static const cancelFailedTitle = 'Failed to cancel rental';
  static const cancelNotAllowed =
      'This rental can no longer be cancelled online. Rentals that are '
      'already in use have to be returned instead.';

  static const paymentTitle = 'Payment';
  static const payNow = 'Pay now';
  static const vehicleDetails = 'Vehicle Details';
  static const notesCardTitle = 'Notes';
  static const bookingNote = 'Your Booking Note';
  static const approvalNote = 'Approval Note';
  static const pickupNote = 'Pickup Note';
  static const returnNote = 'Return Note';
  static const periodTitle = 'Rental Period';
  static const pickUp = 'Pick-up';
  static const returnLabel = 'Return';
  static const returnedLabel = 'Returned';
  static String bookedUntil(String date) => 'Booked until $date';
  static const summaryTitle = 'Payment Summary';
  static const dailyRate = 'Daily rate';
  static const duration = 'Duration';
  static const subtotal = 'Subtotal';
  static const savings = 'Savings';
  static const total = 'Total';
  static String roundedNote(int days, String rate) =>
      'The daily rate is rounded for display. The subtotal and total use the '
      'exact rate, so $days × $rate can differ from the total by a cent '
      'or two.';

  static const timelineTitle = 'Status Timeline';
  static const requestSubmitted = 'Request Submitted';
  static const bookingConfirmed = 'Booking Confirmed';
  static const pickupScheduled = 'Pick-up Scheduled';
  static const rentalActive = 'Rental Active';
  static const returnComplete = 'Return & Complete';
  static const waitingReview = 'Waiting for an admin to review the request';
  static const adminApproved = 'An admin approved the request';
  static String approvedAt(String at) => 'Approved $at';
  static String pickUpFrom(String date) => 'Pick-up from $date';
  static String pickedUpAt(String at) => 'Picked up $at';
  static const vehiclePickedUp = 'The vehicle was picked up';
  static const startsAtPickup = 'Starts at pick-up';
  static String inUseSince(String at) => 'In use since $at';
  static const vehicleWithYou = 'The vehicle is with you';
  static const vehicleWasInUse = 'The vehicle was in use';
  static String returnDue(String date) => 'Return due $date';
  static String returnedAtLabel(String at) => 'Returned $at';
  static const vehicleReturned = 'The vehicle was returned';
  static String startsOn(String date) => 'Starts $date';
  static String returnsOn(String date) => 'Returns $date';
  static const cancelledTitle = 'Rental Cancelled';
  static const cancelledDescription = 'This rental has been cancelled.';

  static const detailErrorTitle = 'Failed to load the rental';
  static const detailErrorMessage =
      'Please check your connection and try again.';
  static const pageNotFoundTitle = 'Page Not Found';
  static const pageNotFoundMessage =
      "Sorry, we couldn't find the page you're looking for. It might have "
      "been moved or doesn't exist.";
  static const myRentals = 'My Rentals';
}

abstract final class RentalsProposedCopy {
  static const uncertainTitle = 'We could not confirm your request';
  static const uncertainBody =
      'The request may or may not have reached us. Do not send it again. '
      'Check My Rentals first: if it is listed there, it was received.';
  static const checkAgain = 'Check again';
  static const uncertainPaused =
      'Sending is paused so the request is not created twice.';
  static const expiresNote =
      'If no administrator confirms it within 24 hours, the request '
      'expires.';
  static const genericError =
      'Something went wrong. Check your connection and try again.';
}
