import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';

final rentalFixtureToday = DateTime(2027, 3, 10);

const corolla = RentalCar(
  id: 101,
  brand: 'Toyota',
  model: 'Corolla',
  licensePlate: '34 ABC 101',
);

const bmw = RentalCar(
  id: 102,
  brand: 'BMW',
  model: '320i',
  licensePlate: '06 BMW 320',
);

const tesla = RentalCar(
  id: 103,
  brand: 'Tesla',
  model: 'Model 3',
  licensePlate: '35 TSL 003',
);

const golf = RentalCar(
  id: 104,
  brand: 'Volkswagen',
  model: 'Golf',
  licensePlate: '16 VWG 104',
);

const crv = RentalCar(
  id: 105,
  brand: 'Honda',
  model: 'CR-V',
  licensePlate: '07 HND 105',
);

const glc = RentalCar(
  id: 107,
  brand: 'Mercedes',
  model: 'GLC 300 4MATIC Coupe',
  licensePlate: '34 MBZ 107',
);

final rentalRequested = Rental(
  id: 1042,
  car: corolla,
  startDate: DateTime(2027, 3, 12),
  endDate: DateTime(2027, 3, 15),
  days: 4,
  dailyPrice: 49.14,
  totalPrice: 196.56,
  currency: 'USD',
  status: RentalStatus.requested,
  createTime: DateTime(2027, 3, 9, 14, 32),
  originalPrice: 208,
  totalSavings: 11.44,
  priceAdjustments: const [
    RentalPriceAdjustment(
      code: 'EARLY_BOOKING',
      label: 'Early booking discount',
      amount: -20.8,
    ),
    RentalPriceAdjustment(
      code: 'WEEKEND',
      label: 'Weekend pricing',
      amount: 9.36,
    ),
  ],
  notes: 'I will pick the car up around noon.',
);

final rentalConfirmedPayable = Rental(
  id: 1041,
  car: bmw,
  startDate: DateTime(2027, 3, 14),
  endDate: DateTime(2027, 3, 17),
  days: 4,
  dailyPrice: 89,
  totalPrice: 356,
  currency: 'USD',
  status: RentalStatus.confirmed,
  createTime: DateTime(2027, 3, 8, 9, 5),
  originalPrice: 356,
  totalSavings: 0,
  approvalNotes: 'Approved. Bring a valid driver license to the pick-up.',
  paymentOpensOn: DateTime(2027, 3, 9),
  paymentDueBy: DateTime(2027, 3, 11, 18),
  confirmedAt: DateTime(2027, 3, 9, 16, 10),
);

final rentalConfirmedLater = Rental(
  id: 1040,
  car: tesla,
  startDate: DateTime(2027, 3, 20),
  endDate: DateTime(2027, 3, 24),
  days: 5,
  dailyPrice: 110,
  totalPrice: 550,
  currency: 'USD',
  status: RentalStatus.confirmed,
  createTime: DateTime(2027, 3, 7, 18, 20),
  originalPrice: 550,
  totalSavings: 0,
  paymentOpensOn: DateTime(2027, 3, 15),
  paymentDueBy: DateTime(2027, 3, 18, 12),
  confirmedAt: DateTime(2027, 3, 8, 10, 45),
);

final rentalConfirmedAuthorized = Rental(
  id: 1039,
  car: golf,
  startDate: DateTime(2027, 3, 11),
  endDate: DateTime(2027, 3, 13),
  days: 3,
  dailyPrice: 48.5,
  totalPrice: 145.5,
  currency: 'EUR',
  status: RentalStatus.confirmed,
  createTime: DateTime(2027, 3, 5, 11, 15),
  originalPrice: 145.5,
  totalSavings: 0,
  paymentOpensOn: DateTime(2027, 3, 6),
  paymentStatus: RentalPaymentStatus.authorized,
  confirmedAt: DateTime(2027, 3, 5, 15, 30),
);

final rentalInUse = Rental(
  id: 1038,
  car: const RentalCar(
    id: 106,
    brand: 'Toyota',
    model: 'RAV4',
    licensePlate: '34 RAV 106',
  ),
  startDate: DateTime(2027, 3, 8),
  endDate: DateTime(2027, 3, 12),
  days: 5,
  dailyPrice: 74,
  totalPrice: 370,
  currency: 'USD',
  status: RentalStatus.inUse,
  createTime: DateTime(2027, 3, 1, 8, 40),
  originalPrice: 370,
  totalSavings: 0,
  pickupNotes: 'Picked up with a full tank and no visible damage.',
  paymentStatus: RentalPaymentStatus.captured,
  confirmedAt: DateTime(2027, 3, 1, 13, 5),
  pickedUpAt: DateTime(2027, 3, 8, 10, 5),
);

final rentalReturned = Rental(
  id: 1030,
  car: bmw,
  startDate: DateTime(2027, 2, 20),
  endDate: DateTime(2027, 2, 23),
  days: 4,
  dailyPrice: 89,
  totalPrice: 356,
  currency: 'USD',
  status: RentalStatus.returned,
  createTime: DateTime(2027, 2, 15, 19, 50),
  originalPrice: 356,
  totalSavings: 0,
  returnNotes: 'Returned clean with a full tank.',
  paymentStatus: RentalPaymentStatus.captured,
  confirmedAt: DateTime(2027, 2, 16, 9, 30),
  pickedUpAt: DateTime(2027, 2, 20, 9, 55),
  returnedAt: DateTime(2027, 2, 23, 17, 40),
);

final rentalCancelledByCustomer = Rental(
  id: 1025,
  car: crv,
  startDate: DateTime(2027, 2, 12),
  endDate: DateTime(2027, 2, 14),
  days: 3,
  dailyPrice: 2450,
  totalPrice: 7350,
  currency: 'TRY',
  status: RentalStatus.cancelled,
  createTime: DateTime(2027, 2, 8, 20, 12),
  originalPrice: 7350,
  totalSavings: 0,
  cancelledBy: CancelledBy.customer,
  cancellationReason: 'My plans changed.',
);

final rentalCancelledBySystem = Rental(
  id: 1021,
  car: golf,
  startDate: DateTime(2027, 2, 5),
  endDate: DateTime(2027, 2, 8),
  days: 4,
  dailyPrice: 48.5,
  totalPrice: 194,
  currency: 'EUR',
  status: RentalStatus.cancelled,
  createTime: DateTime(2027, 2, 1, 7, 30),
  originalPrice: 194,
  totalSavings: 0,
  cancelledBy: CancelledBy.system,
  confirmedAt: DateTime(2027, 2, 1, 12),
);

final rentalCancelledByAdmin = Rental(
  id: 1018,
  car: tesla,
  startDate: DateTime(2027, 1, 28),
  endDate: DateTime(2027, 1, 30),
  days: 3,
  dailyPrice: 110,
  totalPrice: 330,
  currency: 'USD',
  status: RentalStatus.cancelled,
  createTime: DateTime(2027, 1, 24, 16, 5),
  originalPrice: 330,
  totalSavings: 0,
  cancelledBy: CancelledBy.admin,
  cancellationReason: 'The vehicle was sent to maintenance.',
);

final fixtureRentals = <Rental>[
  rentalRequested,
  rentalConfirmedPayable,
  rentalConfirmedLater,
  rentalConfirmedAuthorized,
  rentalInUse,
  rentalReturned,
  rentalCancelledByCustomer,
  rentalCancelledBySystem,
  rentalCancelledByAdmin,
];

final fixtureRentalPage = RentalPage(
  content: fixtureRentals,
  page: 0,
  size: 100,
  totalElements: fixtureRentals.length,
  totalPages: 1,
);

final stressRental = Rental(
  id: 987654,
  car: const RentalCar(
    id: 107,
    brand: 'Mercedes-Benz Maybach Exclusive Collection',
    model: 'S 680 4MATIC Long Wheelbase Night Edition Coupe',
    licensePlate: '34 VERY LONG PLATE 0001 EXTENDED',
  ),
  startDate: DateTime(2027, 3, 12),
  endDate: DateTime(2027, 4, 10),
  days: 30,
  dailyPrice: 1202469.11,
  totalPrice: 36074073.4,
  currency: 'TRY',
  status: RentalStatus.requested,
  createTime: DateTime(2027, 3, 9, 14, 32),
  originalPrice: 37037036.7,
  totalSavings: 962963.3,
  priceAdjustments: const [
    RentalPriceAdjustment(
      code: 'LONG_RENTAL',
      label:
          'Long rental discount applied for rentals of more than twenty-five '
          'consecutive days',
      amount: -962963.3,
    ),
  ],
  notes:
      'Please keep the car clean and park it near the entrance. '
      'Thank you very much for your help with this request, it is important.',
  approvalNotes:
      'Approved with a very long note that goes on and on so that the card '
      'has to wrap many lines at a large text scale.',
  cancellationReason:
      'A very long reason that the customer typed into the cancel field '
      'which has to wrap across many lines in the notice.',
  cancelledBy: CancelledBy.customer,
);

List<Rental> manyRentals(int count) {
  return [
    for (var i = 0; i < count; i++)
      Rental(
        id: 2000 + i,
        car: i.isEven ? corolla : glc,
        startDate: DateTime(2027, 3, 12).add(Duration(days: i)),
        endDate: DateTime(2027, 3, 14).add(Duration(days: i)),
        days: 3,
        dailyPrice: 52,
        totalPrice: 156,
        currency: 'USD',
        status: RentalStatus.values[i % RentalStatus.values.length],
        createTime: DateTime(2027, 3, 1).add(Duration(hours: i)),
        cancelledBy: i % 5 == 4 ? CancelledBy.admin : null,
      ),
  ];
}
