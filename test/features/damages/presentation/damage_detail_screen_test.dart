import 'package:car_rental_mobile/src/dev_gallery/cases/damage-detail/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/damage_fixture_data.dart';
import 'package:car_rental_mobile/src/dev_gallery/profile_fixture_data.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_detail_screen.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damages_copy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/phone_harness.dart';

final _expected = <String, List<String>>{
  'default': [
    DamagesCopy.detailTitle,
    'Reported on Mar 2, 2027',
    DamagesCopy.disputeCharge,
    DamagesCopy.damageInformation,
    'Charged',
    'Moderate',
    'Scratch',
    'Front bumper',
  ],
  'reported': ['Reported', 'Not assessed', DamagesCopy.notSpecified],
  'assessed': ['Assessed', 'Minor', 'Glass Damage', 'Windshield'],
  'disputed': ['Disputed', 'Major', 'Tire Damage'],
  'resolved': ['Resolved', 'Moderate', 'Interior Damage'],
  'photos-loading': [DamagesCopy.damageInformation],
  'photo-failed': [DamagesCopy.damageInformation],
  'loading': [DamagesCopy.detailTitle],
  'not-found': [
    DamagesCopy.notFoundTitle,
    DamagesCopy.notFoundMessage,
    DamagesCopy.goBack,
  ],
  'error': [
    DamagesCopy.detailErrorTitle,
    DamagesCopy.detailErrorMessage,
    DamagesCopy.tryAgain,
  ],
};

final _tall = <String, List<String>>{
  'default': [
    DamagesCopy.rentalDetails,
    'Toyota Corolla (34 ABC 101)',
    'CR-001041',
    DamagesCopy.costDetails,
    DamagesCopy.repairCost,
    r'$420.00',
    DamagesCopy.yourLiability,
    r'$280.00',
    DamagesCopy.insuranceCoverage,
    DamagesCopy.yes,
    DamagesCopy.assessedOn,
    'Mar 4, 2027',
    DamagesCopy.photos,
  ],
  'reported': ['BMW 320i (06 BMW 320)'],
  'assessed': [DamagesCopy.costDetails, r'$180.00', DamagesCopy.no],
  'disputed': [
    DamagesCopy.disputeOpenTitle,
    DamagesCopy.disputedOn,
    'Feb 18, 2027, 7:05 PM',
    DamagesCopy.originalLiability,
    r'$640.00',
    DamagesCopy.yourReason,
    'The tire was already worn when I picked the car up.',
    DamagesCopy.yourComments,
    DamagesCopy.photos,
  ],
  'resolved': [
    DamagesCopy.disputeResolvedTitle,
    DamagesCopy.originalLiability,
    '€300.00',
    DamagesCopy.finalLiability,
    '€120.00',
    DamagesCopy.refunded,
    '€180.00',
    DamagesCopy.resolvedOn,
    DamagesCopy.yourReason,
    DamagesCopy.teamNotes,
    'After checking the pickup photos we reduced the charge.',
  ],
};

final _absent = <String, List<String>>{
  'reported': [
    DamagesCopy.disputeCharge,
    DamagesCopy.costDetails,
    DamagesCopy.photos,
    DamagesCopy.disputeOpenTitle,
  ],
  'assessed': [DamagesCopy.disputeCharge, DamagesCopy.disputeOpenTitle],
  'disputed': [DamagesCopy.disputeCharge, DamagesCopy.finalLiability],
  'resolved': [
    DamagesCopy.disputeCharge,
    DamagesCopy.disputeOpenTitle,
    DamagesCopy.photos,
  ],
};

DamageDetailScreen _screen(
  DamageDetailViewState state, {
  VoidCallback? onDispute,
  VoidCallback? onRetry,
  VoidCallback? onBack,
  ValueChanged<int>? onOpenRental,
}) {
  return DamageDetailScreen(
    state: state,
    imageBuilder: fixtureImageBuilder,
    onBack: onBack ?? () {},
    onRetry: onRetry ?? () {},
    onDispute: onDispute ?? () {},
    onOpenRental: onOpenRental ?? (_) {},
  );
}

void main() {
  defineStateRenderTests(damageDetailScreen, _expected);

  group('DMG-01 detail at full height', () {
    for (final id in _tall.keys) {
      testWidgets(id, (tester) async {
        await pumpPhoneWidget(
          tester,
          Builder(builder: damageDetailScreen.stateOf(id).builder),
          height: 3200,
        );
        expect(tester.takeException(), isNull);
        for (final text in _tall[id]!) {
          expect(find.text(text), findsWidgets, reason: text);
        }
        for (final text in _absent[id] ?? const <String>[]) {
          expect(find.text(text), findsNothing, reason: text);
        }
      });
    }
  });

  group('DMG-02 dispute entry', () {
    testWidgets('only a Charged report offers Dispute Charge', (tester) async {
      for (final status in DamageStatus.values) {
        final damage = DamageReport(
          id: 1,
          rentalId: 2,
          carId: 3,
          carLicensePlate: '35 XYZ 999',
          description: 'Scuff',
          category: DamageCategory.scratch,
          status: status,
          reportedAt: DateTime(2027, 3, 1),
        );
        await pumpPhoneWidget(
          tester,
          _screen(DamageDetailViewState(damage: damage)),
        );
        expect(
          find.text(DamagesCopy.disputeCharge),
          status == DamageStatus.charged ? findsOneWidget : findsNothing,
          reason: status.name,
        );
      }
    });

    testWidgets('the button and the rental link call their callbacks', (
      tester,
    ) async {
      var disputes = 0;
      int? rental;
      await pumpPhoneWidget(
        tester,
        _screen(
          DamageDetailViewState(damage: damageCharged),
          onDispute: () => disputes++,
          onOpenRental: (id) => rental = id,
        ),
        height: 3000,
      );
      await tester.tap(find.text(DamagesCopy.disputeCharge));
      await tester.tap(find.text('CR-001041'));
      expect(disputes, 1);
      expect(rental, 1041);
    });
  });

  group('DMG-03 photos', () {
    testWidgets('a loading photo shows a progress tile', (tester) async {
      await pumpPhoneWidget(
        tester,
        Builder(builder: damageDetailScreen.stateOf('photos-loading').builder),
        height: 3200,
      );
      expect(find.byType(CircularProgressIndicator), findsNWidgets(2));
    });

    testWidgets('a failed photo shows the placeholder, the rest load', (
      tester,
    ) async {
      await pumpPhoneWidget(
        tester,
        Builder(builder: damageDetailScreen.stateOf('photo-failed').builder),
        height: 3200,
      );
      expect(find.byIcon(Icons.broken_image_outlined), findsNWidgets(2));
      expect(find.byIcon(Icons.photo_outlined), findsOneWidget);
    });

    testWidgets('each tile carries its file name as the label', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPhoneWidget(
        tester,
        _screen(DamageDetailViewState(damage: damageCharged)),
        height: 3200,
      );
      await tester.pump();
      expect(find.bySemanticsLabel('front-bumper-1.jpg'), findsOneWidget);
      expect(find.bySemanticsLabel('wide-shot.jpg'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('states', () {
    testWidgets('Go Back and Try again call their callbacks', (tester) async {
      var backs = 0;
      var retries = 0;
      await pumpPhoneWidget(
        tester,
        _screen(
          const DamageDetailViewState(status: DamageDetailStatus.notFound),
          onBack: () => backs++,
        ),
      );
      await tester.tap(find.text(DamagesCopy.goBack));
      expect(backs, 1);
      await pumpPhoneWidget(
        tester,
        _screen(
          const DamageDetailViewState(status: DamageDetailStatus.failure),
          onRetry: () => retries++,
        ),
      );
      await tester.tap(find.text(DamagesCopy.tryAgain));
      expect(retries, 1);
    });
  });

  group('stress', () {
    final longText = List.filled(40, 'Unbroken-description-text').join(' ');
    final heavy = DamageReport(
      id: 1,
      rentalId: 9223372036854775,
      carId: 1,
      carLicensePlate: 'ZZ' * 20,
      car: DamageCar(brand: 'B' * 40, model: 'M' * 40, licensePlate: 'ZZ' * 20),
      description: 'x' * 400,
      category: DamageCategory.interiorDamage,
      severity: DamageSeverity.totalLoss,
      status: DamageStatus.resolved,
      damageLocation: 'L' * 200,
      reportedAt: DateTime(2027, 12, 31),
      currency: 'JPY',
      repairCostEstimate: 98765432109,
      customerLiability: 98765432109,
      insuranceCoverage: true,
      assessedAt: DateTime(2027, 12, 31),
      originalLiability: 98765432109,
      refundAmount: 98765432109,
      disputeReason: longText,
      disputeComments: longText,
      disputedAt: DateTime(2027, 12, 30, 23, 59),
      resolutionNotes: longText,
      resolvedAt: DateTime(2027, 12, 31, 23, 59),
      photos: [
        for (var i = 0; i < 9; i++)
          DamagePhoto(
            id: i,
            fileName: '${'f' * 80}-$i.jpg',
            url: '/api/v1/files/damage-photos/$i.jpg',
          ),
      ],
    );
    for (final scale in const [1.0, 2.0]) {
      for (final dark in const [false, true]) {
        testWidgets('heavy report $scale $dark', (tester) async {
          await pumpPhoneWidget(
            tester,
            _screen(DamageDetailViewState(damage: heavy)),
            textScale: scale,
            dark: dark,
            height: 9000,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
