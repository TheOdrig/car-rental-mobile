import 'package:car_rental_mobile/src/features/catalog/domain/availability_calendar.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_detail.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_status.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_summary.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/price_preview.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/similar_car.dart';

final fixtureToday = DateTime(2027, 3, 10);

const fixtureFilterOptions = CarFilterOptions(
  brands: ['BMW', 'Honda', 'Mercedes', 'Tesla', 'Toyota', 'Volkswagen'],
  bodyTypes: ['Hatchback', 'Sedan', 'SUV'],
  transmissionTypes: ['Automatic', 'Manual'],
  fuelTypes: ['Diesel', 'Electric', 'Gasoline', 'Hybrid'],
);

const fixtureCars = <CarSummary>[
  CarSummary(
    id: 101,
    brand: 'Toyota',
    model: 'Corolla',
    productionYear: 2024,
    price: 52,
    currency: 'USD',
    fuelType: 'Gasoline',
    transmissionType: 'Automatic',
    seats: 5,
  ),
  CarSummary(
    id: 102,
    brand: 'BMW',
    model: '320i',
    productionYear: 2023,
    price: 89,
    currency: 'USD',
    fuelType: 'Gasoline',
    transmissionType: 'Automatic',
    seats: 5,
  ),
  CarSummary(
    id: 103,
    brand: 'Tesla',
    model: 'Model 3',
    productionYear: 2024,
    price: 110,
    currency: 'USD',
    fuelType: 'Electric',
    transmissionType: 'Automatic',
    seats: 5,
  ),
  CarSummary(
    id: 104,
    brand: 'Volkswagen',
    model: 'Golf',
    productionYear: 2022,
    price: 48.5,
    currency: 'EUR',
    fuelType: 'Diesel',
    transmissionType: 'Manual',
    seats: 5,
  ),
  CarSummary(
    id: 105,
    brand: 'Honda',
    model: 'CR-V',
    productionYear: 2023,
    price: 2450,
    currency: 'TRY',
    fuelType: 'Hybrid',
    transmissionType: 'Automatic',
    seats: 5,
  ),
];

const fixtureFilteredCars = <CarSummary>[
  CarSummary(
    id: 105,
    brand: 'Honda',
    model: 'CR-V',
    productionYear: 2023,
    price: 2450,
    currency: 'TRY',
    fuelType: 'Hybrid',
    transmissionType: 'Automatic',
    seats: 5,
  ),
  CarSummary(
    id: 106,
    brand: 'Toyota',
    model: 'RAV4',
    productionYear: 2024,
    price: 74,
    currency: 'USD',
    fuelType: 'Gasoline',
    transmissionType: 'Automatic',
    seats: 5,
  ),
  CarSummary(
    id: 107,
    brand: 'Mercedes',
    model: 'GLC 300 4MATIC Coupe',
    productionYear: 2023,
    price: 142,
    currency: 'USD',
    fuelType: 'Gasoline',
    transmissionType: 'Automatic',
    seats: 5,
  ),
];

const fixtureCarDetail = CarDetail(
  id: 101,
  brand: 'Toyota',
  model: 'Corolla',
  productionYear: 2024,
  price: 52,
  currency: 'USD',
  status: CarStatus.available,
  fuelType: 'Gasoline',
  transmissionType: 'Automatic',
  seats: 5,
  kilometer: 18450,
  color: 'Pearl White',
  notes:
      'Compact sedan with Bluetooth, a rear camera and low fuel use. '
      'Non-smoking.',
);

const fixtureCarDetailMaintenance = CarDetail(
  id: 101,
  brand: 'Toyota',
  model: 'Corolla',
  productionYear: 2024,
  price: 52,
  currency: 'USD',
  status: CarStatus.maintenance,
  fuelType: 'Gasoline',
  transmissionType: 'Automatic',
  seats: 5,
  kilometer: 18450,
  color: 'Pearl White',
);

const _bookedDays = {16, 17, 18, 19, 26, 27};

AvailabilityCalendar fixtureCalendar() {
  return AvailabilityCalendar(
    carId: 101,
    carName: 'Toyota Corolla',
    month: '2027-03',
    carBlocked: false,
    days: [
      for (var day = 1; day <= 31; day++)
        DayAvailability(
          date: DateTime(2027, 3, day),
          available: !_bookedDays.contains(day),
        ),
    ],
  );
}

const fixtureCalendarBlocked = AvailabilityCalendar(
  carId: 101,
  carName: 'Toyota Corolla',
  month: '2027-03',
  carBlocked: true,
  blockReason: 'Car status is: MAINTENANCE',
  days: [],
);

const fixturePricePreview = PricePreview(
  basePrice: 52,
  baseTotalPrice: 208,
  finalPrice: 196.56,
  effectiveDailyPrice: 49.14,
  totalSavings: 11.44,
  combinedMultiplier: 0.945,
  rentalDays: 4,
  appliedModifiers: [
    PriceModifier(
      strategyName: 'EARLY_BOOKING',
      description: 'Early booking discount',
      multiplier: 0.9,
      isDiscount: true,
      formattedPercentage: '-10%',
    ),
    PriceModifier(
      strategyName: 'WEEKEND',
      description: 'Weekend pricing',
      multiplier: 1.05,
      isDiscount: false,
      formattedPercentage: '+5%',
    ),
  ],
);

const fixtureFallbackPrice = PricePreview(
  basePrice: 52,
  baseTotalPrice: 208,
  finalPrice: 208,
  effectiveDailyPrice: 52,
  totalSavings: 0,
  combinedMultiplier: 1,
  rentalDays: 4,
);

const fixtureSimilar = <SimilarCar>[
  SimilarCar(
    id: 111,
    brand: 'Honda',
    model: 'Civic',
    productionYear: 2023,
    dailyRate: 55,
    totalPrice: 55,
    currency: 'USD',
    bodyType: 'Sedan',
    similarityReasons: ['Same body type', 'Similar price'],
  ),
  SimilarCar(
    id: 112,
    brand: 'Mazda',
    model: '3',
    productionYear: 2024,
    dailyRate: 58,
    totalPrice: 58,
    currency: 'USD',
    bodyType: 'Hatchback',
    similarityReasons: ['Similar price'],
  ),
  SimilarCar(
    id: 113,
    brand: 'Hyundai',
    model: 'Elantra',
    productionYear: 2023,
    dailyRate: 49,
    totalPrice: 49,
    currency: 'USD',
    bodyType: 'Sedan',
    similarityReasons: ['Same fuel type', 'Same body type'],
  ),
];
