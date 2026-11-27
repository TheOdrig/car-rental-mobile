import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _responseFields = <String, List<String>>{
  'AuthResponse': ['accessToken', 'refreshToken', 'expiresIn', 'username'],
  'UserDto': [
    'id',
    'username',
    'email',
    'firstName',
    'lastName',
    'phone',
    'emailVerified',
    'avatarUrl',
  ],
  'AvatarUploadResponse': ['avatarUrl'],
  'PageResponsePublicCarResponse': [
    'content',
    'page',
    'totalPages',
    'totalElements',
  ],
  'PublicCarResponse': [
    'id',
    'brand',
    'model',
    'productionYear',
    'price',
    'currencyType',
    'carStatusType',
    'fuelType',
    'transmissionType',
    'seats',
    'kilometer',
    'color',
    'notes',
    'imageUrl',
    'thumbnailUrl',
  ],
  'FilterOptionsResponse': [
    'brands',
    'bodyTypes',
    'transmissionTypes',
    'fuelTypes',
  ],
  'SimilarCarDto': [
    'id',
    'brand',
    'model',
    'productionYear',
    'dailyRate',
    'totalPrice',
    'currency',
    'bodyType',
    'imageUrl',
    'similarityReasons',
  ],
  'CarAvailabilityCalendarDto': [
    'carId',
    'carName',
    'month',
    'carBlocked',
    'blockReason',
    'days',
  ],
  'DayAvailabilityDto': ['date', 'status'],
  'PricingResponse': [
    'basePrice',
    'baseTotalPrice',
    'finalPrice',
    'effectiveDailyPrice',
    'totalSavings',
    'combinedMultiplier',
    'rentalDays',
    'appliedModifiers',
  ],
  'ModifierDto': [
    'strategyName',
    'description',
    'multiplier',
    'isDiscount',
    'formattedPercentage',
  ],
  'PageResponseRentalResponse': ['content', 'totalPages'],
  'RentalResponse': [
    'id',
    'carSummary',
    'startDate',
    'endDate',
    'days',
    'dailyPrice',
    'totalPrice',
    'currency',
    'status',
    'createTime',
    'originalPrice',
    'totalSavings',
    'priceAdjustments',
    'notes',
    'approvalNotes',
    'pickupNotes',
    'returnNotes',
    'cancellationReason',
    'cancelledBy',
    'paymentOpensOn',
    'paymentStatus',
    'paymentDueBy',
    'confirmedAt',
    'pickedUpAt',
    'returnedAt',
  ],
  'CarSummaryResponse': [
    'id',
    'brand',
    'model',
    'licensePlate',
    'thumbnailUrl',
  ],
  'PriceAdjustment': ['code', 'label', 'amount'],
  'PaymentIntentResult': [
    'status',
    'clientSecret',
    'paymentId',
    'rentalId',
    'amount',
    'currency',
    'publishableKey',
  ],
  'PaymentSummary': [
    'status',
    'paymentId',
    'rentalId',
    'amount',
    'currency',
    'refundedAmount',
    'failureReason',
  ],
  'PageResponseDamageReportDto': ['content', 'totalPages'],
  'DamageReportDto': [
    'id',
    'rentalId',
    'carId',
    'carLicensePlate',
    'carSummary',
    'description',
    'category',
    'severity',
    'status',
    'damageLocation',
    'reportedAt',
    'currency',
    'repairCostEstimate',
    'customerLiability',
    'insuranceCoverage',
    'assessedAt',
    'originalLiability',
    'refundAmount',
    'disputeReason',
    'disputeComments',
    'disputedAt',
    'resolutionNotes',
    'resolvedAt',
    'photos',
  ],
  'DamagePhotoDto': ['id', 'fileName', 'secureUrl', 'fileSize', 'uploadedAt'],
  'ProblemDetail': ['code', 'detail', 'details', 'errors'],
  'FieldProblem': ['field', 'message'],
};

const _requestFields = <String, List<String>>{
  'LoginRequest': ['username', 'password'],
  'RegisterRequest': ['username', 'email', 'password', 'firstName', 'lastName'],
  'RefreshTokenRequest': ['refreshToken'],
  'ForgotPasswordRequest': ['email'],
  'ProfileUpdateRequest': ['firstName', 'lastName', 'phone'],
  'PasswordChangeRequest': ['currentPassword', 'newPassword'],
  'RentalRequest': ['carId', 'startDate', 'endDate', 'notes'],
  'PricingRequest': ['carId', 'startDate', 'endDate'],
  'DamageDisputeRequest': ['reason', 'comments'],
};

const _enumValues = <String, Map<String, List<String>>>{
  'RentalResponse': {
    'status': ['REQUESTED', 'CONFIRMED', 'IN_USE', 'RETURNED', 'CANCELLED'],
    'paymentStatus': [
      'PENDING',
      'AUTHORIZED',
      'CAPTURED',
      'FAILED',
      'REFUNDED',
      'CANCELLED',
    ],
    'cancelledBy': ['CUSTOMER', 'ADMIN', 'SYSTEM'],
  },
  'PaymentSummary': {
    'status': [
      'PENDING',
      'AUTHORIZED',
      'CAPTURED',
      'FAILED',
      'REFUNDED',
      'CANCELLED',
    ],
  },
  'DayAvailabilityDto': {
    'status': ['AVAILABLE', 'UNAVAILABLE'],
  },
  'DamageReportDto': {
    'status': [
      'REPORTED',
      'UNDER_ASSESSMENT',
      'ASSESSED',
      'CHARGED',
      'DISPUTED',
      'RESOLVED',
    ],
    'severity': ['MINOR', 'MODERATE', 'MAJOR', 'TOTAL_LOSS'],
    'category': [
      'SCRATCH',
      'DENT',
      'GLASS_DAMAGE',
      'TIRE_DAMAGE',
      'INTERIOR_DAMAGE',
      'MECHANICAL_DAMAGE',
    ],
  },
};

const _operations = <String, List<String>>{
  '/api/v1/auth/login': ['post'],
  '/api/v1/auth/register': ['post'],
  '/api/v1/auth/refresh': ['post'],
  '/api/v1/auth/logout': ['post'],
  '/api/v1/auth/forgot-password': ['post'],
  '/api/v1/users/me/profile': ['get', 'put'],
  '/api/v1/users/me/password': ['post'],
  '/api/v1/users/me/avatar': ['post', 'delete'],
  '/api/v1/cars/search': ['get'],
  '/api/v1/cars/filter-options': ['get'],
  '/api/v1/cars/{id}': ['get'],
  '/api/v1/cars/{id}/similar': ['get'],
  '/api/v1/cars/{id}/availability/calendar': ['get'],
  '/api/v1/pricing/preview': ['get'],
  '/api/v1/rentals/request': ['post'],
  '/api/v1/rentals/me': ['get'],
  '/api/v1/rentals/{id}': ['get'],
  '/api/v1/rentals/{id}/cancel': ['post'],
  '/api/v1/rentals/{id}/payment-intent': ['post'],
  '/api/v1/rentals/{id}/payment': ['get'],
  '/api/v1/damages/me': ['get'],
  '/api/v1/damages/{id}': ['get'],
  '/api/v1/damages/{id}/dispute': ['post'],
};

void main() {
  final spec = jsonDecode(
    File('contracts/backend/v1/openapi.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final schemas =
      (spec['components'] as Map<String, dynamic>)['schemas']
          as Map<String, dynamic>;
  final paths = spec['paths'] as Map<String, dynamic>;

  Map<String, dynamic> properties(String schema) {
    final node = schemas[schema];
    expect(node, isNotNull, reason: 'schema $schema is missing');
    return ((node as Map<String, dynamic>)['properties']
            as Map<String, dynamic>?) ??
        const {};
  }

  group('response fields the adapters read exist in the pinned contract', () {
    _responseFields.forEach((schema, fields) {
      test(schema, () {
        final known = properties(schema);
        final missing = fields.where((f) => !known.containsKey(f)).toList();
        expect(missing, isEmpty, reason: '$schema lost fields: $missing');
      });
    });
  });

  group('request fields the adapters send exist in the pinned contract', () {
    _requestFields.forEach((schema, fields) {
      test(schema, () {
        final known = properties(schema);
        final missing = fields.where((f) => !known.containsKey(f)).toList();
        expect(missing, isEmpty, reason: '$schema lost fields: $missing');
      });
    });
  });

  group('enum values the adapters map are still declared', () {
    _enumValues.forEach((schema, byField) {
      byField.forEach((field, values) {
        test('$schema.$field', () {
          final declared =
              ((properties(schema)[field] as Map<String, dynamic>)['enum']
                      as List<dynamic>?)
                  ?.cast<String>() ??
              const <String>[];
          final missing = values.where((v) => !declared.contains(v)).toList();
          expect(missing, isEmpty, reason: '$schema.$field lost: $missing');
        });
      });
    });
  });

  group('endpoints the adapters call exist in the pinned contract', () {
    _operations.forEach((path, methods) {
      test(path, () {
        final item = paths[path] as Map<String, dynamic>?;
        expect(item, isNotNull, reason: 'path $path is missing');
        for (final method in methods) {
          expect(item!.containsKey(method), isTrue, reason: '$method $path');
        }
      });
    });
  });

  test('the field lists name only fields the contract is checked against', () {
    expect(_responseFields.keys.every(schemas.containsKey), isTrue);
    expect(_requestFields.keys.every(schemas.containsKey), isTrue);
  });
}
