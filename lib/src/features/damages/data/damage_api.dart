import 'package:car_rental_mobile/src/features/damages/data/damage_failure_mapper.dart';
import 'package:car_rental_mobile/src/features/damages/data/damage_json.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_failure.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_repository.dart';
import 'package:dio/dio.dart';

const _pageSize = 100;
const _maxPages = 50;

class DamageApi implements DamageRepository {
  DamageApi({required this._dio});

  final Dio _dio;

  @override
  Future<List<DamageReport>> myDamages() async {
    final damages = <DamageReport>[];
    final seen = <int>{};
    var page = 0;
    while (page < _maxPages) {
      final data = await _send(
        () => _dio.get<Object?>(
          '/api/v1/damages/me',
          queryParameters: {
            'page': page,
            'size': _pageSize,
            'sort': 'reportedAt,desc',
          },
        ),
      );
      final map = asJsonMap(data);
      final content = map['content'];
      final totalPages = map['totalPages'];
      if (content is! List<dynamic> || totalPages is! num) {
        throw const DamageUnknownFailure();
      }
      for (final item in content) {
        final damage = parseDamage(item);
        if (seen.add(damage.id)) damages.add(damage);
      }
      page++;
      if (page >= totalPages.toInt() || content.isEmpty) return damages;
    }
    throw const DamageUnknownFailure();
  }

  @override
  Future<DamageReport> damage(int id) async {
    final data = await _send(() => _dio.get<Object?>('/api/v1/damages/$id'));
    return parseDamage(data);
  }

  @override
  Future<void> dispute(
    int id, {
    required String reason,
    String? comments,
  }) async {
    final note = comments?.trim();
    final data = await _send(
      () => _dio.post<Object?>(
        '/api/v1/damages/$id/dispute',
        data: {
          'reason': reason.trim(),
          if (note != null && note.isNotEmpty) 'comments': note,
        },
      ),
      afterSend: true,
    );
    if (data is! Map<String, dynamic>) throw const DamageUncertainFailure();
  }

  Future<Object?> _send(
    Future<Response<Object?>> Function() call, {
    bool afterSend = false,
  }) async {
    try {
      return (await call()).data;
    } on DioException catch (error) {
      throw mapDamageException(error, afterSend: afterSend);
    }
  }
}
