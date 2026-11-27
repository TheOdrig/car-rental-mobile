import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _allowed = <String>{};

const _crossFeaturePresentation = <String>{
  'src/features/profile/presentation/secure_image.dart',
  'src/features/profile/presentation/secure_image_view.dart',
  'src/features/catalog/presentation/booking_card.dart',
  'src/features/rentals/presentation/rentals_copy.dart',
  'src/features/catalog/presentation/catalog_copy.dart',
};

const _flutterUi = [
  'package:flutter/material.dart',
  'package:flutter/widgets.dart',
  'package:flutter/cupertino.dart',
  'package:flutter/rendering.dart',
];

List<String> importViolations(String from, String import) {
  final found = <String>[];
  final target = _resolve(from, import);
  final fromFeature = _feature(from);

  if (from.startsWith('src/features/') && _under(target, 'src/app')) {
    found.add('feature imports app composition');
  }
  if (fromFeature != null && target != null) {
    final targetFeature = _feature(target);
    if (targetFeature != null &&
        targetFeature != fromFeature &&
        _layer(target) == 'data') {
      found.add("feature imports another feature's data");
    }
  }
  if (fromFeature != null && target != null) {
    final targetFeature = _feature(target);
    if (targetFeature != null &&
        targetFeature != fromFeature &&
        _layer(target) == 'presentation' &&
        !_crossFeaturePresentation.contains(target)) {
      found.add("feature imports another feature's presentation");
    }
  }
  if (_layer(from) == 'domain') {
    if (_flutterUi.contains(import)) found.add('domain imports Flutter UI');
    if (import.startsWith('package:dio/')) found.add('domain imports Dio');
    if (_layer(target) == 'data' || _layer(target) == 'presentation') {
      found.add('domain imports data or presentation');
    }
  }
  if (_layer(from) == 'presentation' && import.startsWith('package:dio/')) {
    found.add('UI imports Dio');
  }
  if (import.startsWith('package:flutter_stripe/') && _layer(from) != 'data') {
    found.add('flutter_stripe outside a data layer');
  }
  if (import.startsWith('package:image_picker/') && _layer(from) != 'data') {
    found.add('image_picker outside a data layer');
  }
  if (from.startsWith('src/shared/') &&
      (_under(target, 'src/features') || _under(target, 'src/app'))) {
    found.add('shared imports a feature or app composition');
  }
  return found;
}

String? _resolve(String from, String import) {
  const package = 'package:car_rental_mobile/';
  if (import.startsWith(package)) return import.substring(package.length);
  if (import.startsWith('package:') || import.startsWith('dart:')) return null;
  return _normalize('${from.substring(0, from.lastIndexOf('/') + 1)}$import');
}

String _normalize(String path) {
  final parts = <String>[];
  for (final part in path.split('/')) {
    if (part == '..') {
      if (parts.isNotEmpty) parts.removeLast();
    } else if (part != '.') {
      parts.add(part);
    }
  }
  return parts.join('/');
}

bool _under(String? path, String directory) =>
    path != null && path.startsWith('$directory/');

String? _feature(String path) {
  final parts = path.split('/');
  return parts.length > 3 && parts[0] == 'src' && parts[1] == 'features'
      ? parts[2]
      : null;
}

String? _layer(String? path) {
  if (path == null) return null;
  final parts = path.split('/');
  return parts.length > 4 && parts[0] == 'src' && parts[1] == 'features'
      ? parts[3]
      : null;
}

void main() {
  group('rules detect a violation', () {
    const cases = {
      'feature imports app composition': (
        'src/features/home/presentation/page.dart',
        '../../../app/router.dart',
      ),
      "feature imports another feature's data": (
        'src/features/home/application/cubit.dart',
        '../../cars/data/dio_cars_repository.dart',
      ),
      "feature imports another feature's presentation": (
        'src/features/home/presentation/page.dart',
        '../../cars/presentation/car_card.dart',
      ),
      'domain imports Flutter UI': (
        'src/features/home/domain/model.dart',
        'package:flutter/material.dart',
      ),
      'domain imports Dio': (
        'src/features/home/domain/model.dart',
        'package:dio/dio.dart',
      ),
      'domain imports data or presentation': (
        'src/features/home/domain/model.dart',
        '../data/dio_home_repository.dart',
      ),
      'UI imports Dio': (
        'src/features/home/presentation/page.dart',
        'package:dio/dio.dart',
      ),
      'flutter_stripe outside a data layer': (
        'src/features/payments/presentation/pay_rental_screen.dart',
        'package:flutter_stripe/flutter_stripe.dart',
      ),
      'shared imports a feature or app composition': (
        'src/shared/theme/widget.dart',
        'package:car_rental_mobile/src/features/home/domain/model.dart',
      ),
    };
    cases.forEach((rule, sample) {
      test(rule, () {
        expect(importViolations(sample.$1, sample.$2), contains(rule));
      });
    });

    test('flutter_stripe is allowed in a data layer only', () {
      const stripe = 'package:flutter_stripe/flutter_stripe.dart';
      expect(
        importViolations('src/features/payments/data/gateway.dart', stripe),
        isEmpty,
      );
      for (final from in [
        'src/features/payments/domain/gateway.dart',
        'src/features/payments/application/cubit.dart',
        'src/features/payments/presentation/page.dart',
        'src/app/composition.dart',
        'src/shared/theme/widget.dart',
      ]) {
        expect(
          importViolations(from, stripe),
          contains('flutter_stripe outside a data layer'),
          reason: from,
        );
      }
    });

    test('image_picker is allowed in a data layer only', () {
      const picker = 'package:image_picker/image_picker.dart';
      expect(
        importViolations('src/features/profile/data/picker.dart', picker),
        isEmpty,
      );
      for (final from in [
        'src/features/profile/domain/picker.dart',
        'src/features/profile/application/cubit.dart',
        'src/features/profile/presentation/page.dart',
        'src/app/composition.dart',
        'src/shared/theme/widget.dart',
      ]) {
        expect(
          importViolations(from, picker),
          contains('image_picker outside a data layer'),
          reason: from,
        );
      }
    });

    test('the cross-feature presentation allow-list is explicit and small', () {
      expect(_crossFeaturePresentation.length, lessThanOrEqualTo(5));
      expect(
        importViolations(
          'src/features/damages/presentation/a.dart',
          'package:car_rental_mobile/src/features/profile/presentation/secure_image.dart',
        ),
        isEmpty,
      );
    });

    test("a feature may use its own data and another feature's domain", () {
      const from = 'src/features/home/application/cubit.dart';
      expect(
        importViolations(from, '../data/dio_home_repository.dart'),
        isEmpty,
      );
      expect(importViolations(from, '../../auth/domain/session.dart'), isEmpty);
    });
  });

  test('lib/ follows the dependency rules', () {
    final importLine = RegExp(r'''^\s*(?:import|export)\s+'([^']+)'.*$''');
    final broken = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    for (final file in files) {
      final from = file.path.replaceAll(r'\', '/').substring('lib/'.length);
      for (final line in file.readAsLinesSync()) {
        final import = importLine.firstMatch(line)?.group(1);
        if (import == null) continue;
        for (final rule in importViolations(from, import)) {
          final entry = '$from -> $import: $rule';
          if (!_allowed.contains(entry)) broken.add(entry);
        }
      }
    }
    expect(broken, isEmpty, reason: broken.join('\n'));
  });
}
