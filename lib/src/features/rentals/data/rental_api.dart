import 'package:car_rental_mobile/src/features/rentals/data/rental_failure_mapper.dart';
import 'package:car_rental_mobile/src/features/rentals/data/rental_json.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_draft.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_failure.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_repository.dart';
import 'package:dio/dio.dart';

const _isRelease = bool.fromEnvironment('dart.vm.product');
const _pageSize = 100;
const _maxPages = 50;

class RentalApi implements RentalRepository {
  RentalApi({required this._dio, this.allowCleartextImages = !_isRelease});

  final Dio _dio;
  final bool allowCleartextImages;

  @override
  Future<Rental> requestRental(RentalDraft draft) async {
    final notes = draft.notes?.trim();
    final data = await _send(
      () => _dio.post<Object?>(
        '/api/v1/rentals/request',
        data: {
          'carId': draft.carId,
          'startDate': formatApiDate(draft.startDate),
          'endDate': formatApiDate(draft.endDate),
          if (notes != null && notes.isNotEmpty) 'notes': notes,
        },
      ),
      afterSend: true,
    );
    try {
      return parseRental(data, allowCleartextImages);
    } on RentalFailure {
      throw const RentalUncertainFailure();
    }
  }

  @override
  Future<List<Rental>> myRentals() async {
    final rentals = <Rental>[];
    final seen = <int>{};
    var page = 0;
    while (page < _maxPages) {
      final data = await _send(
        () => _dio.get<Object?>(
          '/api/v1/rentals/me',
          queryParameters: {
            'page': page,
            'size': _pageSize,
            'sort': 'createTime,desc',
          },
        ),
      );
      final map = asJsonMap(data);
      final content = map['content'];
      final totalPages = map['totalPages'];
      if (content is! List<dynamic> || totalPages is! num) {
        throw const RentalUnknownFailure();
      }
      for (final item in content) {
        final rental = parseRental(item, allowCleartextImages);
        if (seen.add(rental.id)) rentals.add(rental);
      }
      page++;
      if (page >= totalPages.toInt() || content.isEmpty) return rentals;
    }
    throw const RentalUnknownFailure();
  }

  @override
  Future<Rental> rental(int id) async {
    final data = await _send(() => _dio.get<Object?>('/api/v1/rentals/$id'));
    return parseRental(data, allowCleartextImages);
  }

  @override
  Future<Rental> cancelRental(int id) async {
    final data = await _send(
      () => _dio.post<Object?>('/api/v1/rentals/$id/cancel'),
    );
    return parseRental(data, allowCleartextImages);
  }

  Future<Object?> _send(
    Future<Response<Object?>> Function() call, {
    bool afterSend = false,
  }) async {
    try {
      return (await call()).data;
    } on DioException catch (error) {
      throw mapRentalException(error, afterSend: afterSend);
    }
  }
}
