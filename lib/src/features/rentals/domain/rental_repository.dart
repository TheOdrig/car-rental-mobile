import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_draft.dart';

abstract interface class RentalRepository {
  Future<Rental> requestRental(RentalDraft draft);

  Future<List<Rental>> myRentals();

  Future<Rental> rental(int id);

  Future<Rental> cancelRental(int id);
}
