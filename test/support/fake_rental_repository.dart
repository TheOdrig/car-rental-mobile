import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_draft.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_failure.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_repository.dart';

class FakeRentalRepository implements RentalRepository {
  Future<Rental> Function(RentalDraft draft)? onRequest;
  Future<List<Rental>> Function()? onMine;
  Future<Rental> Function(int id)? onRental;
  Future<Rental> Function(int id)? onCancel;

  final List<RentalDraft> requests = [];
  final List<int> cancels = [];
  int mineCalls = 0;
  int rentalCalls = 0;

  @override
  Future<Rental> requestRental(RentalDraft draft) {
    requests.add(draft);
    final handler = onRequest;
    if (handler == null) throw StateError('no request handler');
    return handler(draft);
  }

  @override
  Future<List<Rental>> myRentals() {
    mineCalls++;
    final handler = onMine;
    return handler == null ? Future.value(const []) : handler();
  }

  @override
  Future<Rental> rental(int id) {
    rentalCalls++;
    final handler = onRental;
    if (handler == null) throw StateError('no rental handler');
    return handler(id);
  }

  @override
  Future<Rental> cancelRental(int id) {
    cancels.add(id);
    final handler = onCancel;
    if (handler == null) throw StateError('no cancel handler');
    return handler(id);
  }
}

Future<T> rentalFailure<T>(RentalFailure failure) => Future.error(failure);
