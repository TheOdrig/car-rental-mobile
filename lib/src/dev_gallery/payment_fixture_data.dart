import 'package:car_rental_mobile/src/features/payments/presentation/pay_rental_view_state.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_payment_card.dart';

class PaymentIntentResultFixture {
  const PaymentIntentResultFixture({
    required this.paymentId,
    required this.rentalId,
    required this.paymentIntentId,
    required this.clientSecret,
    required this.status,
    required this.amount,
    required this.currency,
    this.publishableKey,
  });

  final int paymentId;
  final int rentalId;
  final String paymentIntentId;
  final String clientSecret;
  final String? publishableKey;
  final String status;
  final double amount;
  final String currency;
}

class PaymentSummaryFixture {
  const PaymentSummaryFixture({
    required this.paymentId,
    required this.rentalId,
    required this.status,
    required this.amount,
    required this.currency,
    this.refundedAmount,
    this.failureReason,
  });

  final int paymentId;
  final int rentalId;
  final String status;
  final double amount;
  final String currency;
  final double? refundedAmount;
  final String? failureReason;
}

const intentPending = PaymentIntentResultFixture(
  paymentId: 501,
  rentalId: 1041,
  paymentIntentId: 'pi_3Fixture1041',
  clientSecret: 'pi_3Fixture1041_secret_fixture',
  publishableKey: 'pk_test_fixture',
  status: 'PENDING',
  amount: 356,
  currency: 'USD',
);

const intentStubAuthorized = PaymentIntentResultFixture(
  paymentId: 501,
  rentalId: 1041,
  paymentIntentId: 'stub_pi_8f3a2c1d9e7b4a60',
  clientSecret: 'stub_secret_stub_pi_8f3a2c1d9e7b4a60',
  status: 'AUTHORIZED',
  amount: 356,
  currency: 'USD',
);

PayRentalViewState payReady({
  PaymentIntentResultFixture intent = intentPending,
  String? inlineError,
  bool sheetDismissed = false,
  bool sheetOpen = false,
  DateTime? payBy,
}) {
  return PayRentalViewState(
    rentalId: intent.rentalId,
    phase: PayRentalPhase.ready,
    amount: intent.amount,
    currency: intent.currency,
    payBy: payBy ?? DateTime(2027, 3, 11, 18),
    inlineError: inlineError,
    sheetDismissed: sheetDismissed,
    sheetOpen: sheetOpen,
  );
}

const _fixtureCar = RentalCar(
  id: 102,
  brand: 'BMW',
  model: '320i',
  licensePlate: '06 BMW 320',
);

Rental _confirmed({
  required int id,
  required RentalPaymentStatus? paymentStatus,
  RentalCar car = _fixtureCar,
  double total = 356,
  String currency = 'USD',
  DateTime? opensOn,
}) {
  return Rental(
    id: id,
    car: car,
    startDate: DateTime(2027, 3, 14),
    endDate: DateTime(2027, 3, 17),
    days: 4,
    dailyPrice: total / 4,
    totalPrice: total,
    currency: currency,
    status: RentalStatus.confirmed,
    createTime: DateTime(2027, 3, 8, 9, 5),
    originalPrice: total,
    totalSavings: 0,
    approvalNotes: 'Approved. Bring a valid driver license to the pick-up.',
    paymentOpensOn: opensOn ?? DateTime(2027, 3, 9),
    paymentDueBy: DateTime(2027, 3, 11, 18),
    paymentStatus: paymentStatus,
    confirmedAt: DateTime(2027, 3, 9, 16, 10),
  );
}

Rental _cancelled({
  required int id,
  required RentalPaymentStatus paymentStatus,
  double total = 356,
}) {
  return Rental(
    id: id,
    car: _fixtureCar,
    startDate: DateTime(2027, 3, 14),
    endDate: DateTime(2027, 3, 17),
    days: 4,
    dailyPrice: total / 4,
    totalPrice: total,
    currency: 'USD',
    status: RentalStatus.cancelled,
    createTime: DateTime(2027, 3, 8, 9, 5),
    originalPrice: total,
    totalSavings: 0,
    cancelledBy: CancelledBy.customer,
    paymentStatus: paymentStatus,
    confirmedAt: DateTime(2027, 3, 9, 16, 10),
  );
}

final rentalPayUnpaid = _confirmed(id: 1041, paymentStatus: null);

final rentalPayPending = _confirmed(
  id: 1041,
  paymentStatus: RentalPaymentStatus.pending,
);

final rentalPayFailed = _confirmed(
  id: 1041,
  paymentStatus: RentalPaymentStatus.failed,
);

final rentalPayCancelledAttempt = _confirmed(
  id: 1041,
  paymentStatus: RentalPaymentStatus.cancelled,
);

final rentalPayLater = _confirmed(
  id: 1041,
  paymentStatus: RentalPaymentStatus.pending,
  opensOn: DateTime(2027, 3, 15),
);

final rentalPayAuthorized = _confirmed(
  id: 1039,
  paymentStatus: RentalPaymentStatus.authorized,
  total: 145.5,
  currency: 'EUR',
);

final rentalPayCapturedConfirmed = _confirmed(
  id: 1045,
  paymentStatus: RentalPaymentStatus.captured,
);

final rentalPayCancelledReleased = _cancelled(
  id: 1043,
  paymentStatus: RentalPaymentStatus.cancelled,
);

final rentalPayCancelledRefunded = _cancelled(
  id: 1044,
  paymentStatus: RentalPaymentStatus.refunded,
);

const summaryPending = PaymentSummaryFixture(
  paymentId: 501,
  rentalId: 1041,
  status: 'PENDING',
  amount: 356,
  currency: 'USD',
);

const summaryAuthorized = PaymentSummaryFixture(
  paymentId: 502,
  rentalId: 1039,
  status: 'AUTHORIZED',
  amount: 145.5,
  currency: 'EUR',
);

const summaryCaptured = PaymentSummaryFixture(
  paymentId: 503,
  rentalId: 1038,
  status: 'CAPTURED',
  amount: 370,
  currency: 'USD',
);

const summaryFailed = PaymentSummaryFixture(
  paymentId: 501,
  rentalId: 1041,
  status: 'FAILED',
  amount: 356,
  currency: 'USD',
  failureReason: 'Your card was declined.',
);

const summaryCancelledAttempt = PaymentSummaryFixture(
  paymentId: 501,
  rentalId: 1041,
  status: 'CANCELLED',
  amount: 356,
  currency: 'USD',
  refundedAmount: 0,
);

const summaryReleased = PaymentSummaryFixture(
  paymentId: 504,
  rentalId: 1043,
  status: 'CANCELLED',
  amount: 356,
  currency: 'USD',
  refundedAmount: 0,
);

const summaryRefunded = PaymentSummaryFixture(
  paymentId: 505,
  rentalId: 1044,
  status: 'REFUNDED',
  amount: 356,
  currency: 'USD',
  refundedAmount: 356,
);

const summaryPartialRefund = PaymentSummaryFixture(
  paymentId: 506,
  rentalId: 1030,
  status: 'CAPTURED',
  amount: 356,
  currency: 'USD',
  refundedAmount: 89,
);

RentalPaymentInfo paymentInfo(PaymentSummaryFixture fixture) {
  return RentalPaymentInfo(
    summary: RentalPaymentSummaryView(
      status: RentalPaymentStatus.fromApi(fixture.status)!,
      amount: fixture.amount,
      currency: fixture.currency,
      refundedAmount: fixture.refundedAmount,
      failureReason: fixture.failureReason,
    ),
  );
}
