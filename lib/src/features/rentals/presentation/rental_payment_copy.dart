abstract final class RentalPaymentsCopy {
  static const awaitingPayment = 'Awaiting payment';
  static const authorized = 'Authorized';
  static const paid = 'Paid';
  static const failed = 'Failed';
  static const refunded = 'Refunded';
  static const cancelled = 'Cancelled';
  static const statusLabel = 'Status';
  static const amount = 'Amount';
  static const amountNotCharged = 'Amount (not charged)';
  static const refundedRow = 'Refunded';
  static const notCharged =
      'This payment was cancelled and no money was taken.';
  static const notStarted = 'No payment has been started for this rental yet.';
  static const loadFailed = 'Payment status could not be loaded.';
  static const payAgain = 'Pay again';
  static const authorizedNote =
      'Your card is authorized. The amount is captured when you pick up the '
      'car.';
}

abstract final class RentalPaymentsProposedCopy {
  static const cancelUnpaid =
      'No payment was taken for this rental, so there is nothing to refund.';
  static String cancelAuthorized(String amount) =>
      'Your card is not charged. The hold of $amount on your card is '
      'released.';
  static String cancelCaptured(String amount) =>
      'The payment of $amount was already taken. It is refunded to your card '
      'in full.';
  static const cancelPaymentFailed =
      'The payment could not be released, so the rental was not cancelled. '
      'Try again in a moment.';
}
