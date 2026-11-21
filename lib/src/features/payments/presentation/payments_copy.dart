abstract final class PaymentsCopy {
  static const screenTitle = 'Pay for Rental';
  static String heading(String reference) => 'Pay for rental $reference';
  static const demoLead =
      'Demo: Stripe test mode, use card 4242 4242 4242 4242';
  static const demoTail =
      ' with any future expiry date, any 3-digit CVC and any postal code. No '
      'real money is charged.';
  static const amountToAuthorize = 'Amount to authorize';
  static String pay(String amount) => 'Pay $amount';
  static const processingButton = 'Processing...';
  static const preparing = 'Preparing your payment...';
  static const authorizing = 'Authorizing your payment...';
  static const authorizedTitle = 'Payment held; charged at pickup';
  static const authorizedMessage =
      'Your card is authorized. The amount is captured when you pick up the '
      'car.';
  static const offSessionNotice =
      'By paying you allow us to charge the saved card later for late-return '
      'penalties or damage found on return.';
  static const confirmingTitle = 'We are confirming your payment';
  static const confirmingMessage =
      'The confirmation is taking longer than expected. Refresh the status '
      'below. Do not pay again.';
  static const refreshStatus = 'Refresh status';
  static const failedTitle = 'Payment failed';
  static const declinedFallback = 'The payment was declined.';
  static const sheetFallback = 'The payment could not be completed.';
  static const tryAgain = 'Try again';
  static const attemptCancelledTitle = 'Payment cancelled';
  static const attemptCancelledMessage =
      'The earlier payment attempt was cancelled. You can start a new one.';
  static const payAgain = 'Pay again';
  static const viewRental = 'View rental';
  static const myRentals = 'My rentals';

  static const windowNotOpenTitle = 'Payment is not open yet';
  static const windowNotOpenMessage =
      'Payment opens shortly before your rental starts. Please come back '
      'closer to the start date.';
  static String windowOpensOn(String date) => 'Payment opens on $date.';
  static const deadlineTitle = 'Payment deadline has passed';
  static const deadlineMessage =
      'The time to pay for this rental has run out, so it can no longer be '
      'paid. The rental is released automatically.';
  static const notConfirmedTitle = 'Rental not confirmed yet';
  static const notConfirmedMessage =
      'Payment opens once an administrator has confirmed your rental '
      'request. Check back after it is confirmed.';
  static const settledTitle = 'Already paid';
  static const settledMessage =
      'The payment for this rental is already settled. There is nothing '
      'more to pay.';
  static const notFoundTitle = 'Rental not found';
  static const notFoundMessage =
      'We could not find this rental or its payment.';
  static const unavailableTitle = 'Payment unavailable';
  static const unavailableMessage =
      'The payment service could not be reached. Please try again in a '
      'moment.';
  static const configMissingTitle = 'Payments are not configured';
  static const configMissingMessage =
      'The Stripe test-mode publishable key is missing on this server, so '
      'the payment form cannot be shown.';
  static const rentalCancelledTitle = 'Rental Cancelled';
  static const rentalCancelledMessage = 'This rental has been cancelled.';
}

abstract final class PaymentsProposedCopy {
  static const sheetDismissed = 'You closed the payment sheet before paying.';
  static const statusUnreachable =
      'Your payment may have gone through. Do not pay again; refresh the '
      'status instead.';
}
