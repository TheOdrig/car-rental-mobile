import 'package:car_rental_mobile/src/dev_gallery/cases/damage-list/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/damage_fixture_data.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_list_screen.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damages_copy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/phone_harness.dart';

final _expected = <String, List<String>>{
  'default': [
    DamagesCopy.listTitle,
    DamagesCopy.listDescription,
    'Toyota Corolla (34 ABC 101)',
    'Charged',
    'Moderate',
    'Mar 2, 2027',
    r'Your Liability: $280.00',
    DamagesCopy.disputeCharge,
  ],
  'loading': [DamagesCopy.listTitle],
  'empty': [DamagesCopy.emptyTitle, DamagesCopy.emptyDescription],
  'error': [
    DamagesCopy.listErrorTitle,
    DamagesCopy.listErrorMessage,
    DamagesCopy.tryAgain,
  ],
};

DamageListScreen _screen(
  DamageListViewState state, {
  ValueChanged<int>? onOpen,
  ValueChanged<DamageReport>? onDispute,
  VoidCallback? onRetry,
}) {
  return DamageListScreen(
    state: state,
    onBack: () {},
    onRetry: onRetry ?? () {},
    onOpenDamage: onOpen ?? (_) {},
    onDispute: onDispute ?? (_) {},
  );
}

void main() {
  defineStateRenderTests(damageListScreen, _expected);

  group('DMG-01 list', () {
    testWidgets('every status shows its web label and the right buttons', (
      tester,
    ) async {
      await pumpPhoneWidget(
        tester,
        _screen(DamageListViewState(damages: damageListFixture)),
        height: 4000,
      );
      for (final label in [
        'Charged',
        'Reported',
        'Under Assessment',
        'Assessed',
        'Disputed',
        'Resolved',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text(DamagesCopy.disputeCharge), findsOneWidget);
      expect(find.text('Not assessed'), findsNWidgets(2));
      expect(find.text('Minor'), findsOneWidget);
      expect(find.text('Major'), findsOneWidget);
    });

    testWidgets('the liability line is hidden at zero and unset', (
      tester,
    ) async {
      await pumpPhoneWidget(
        tester,
        _screen(DamageListViewState(damages: [damageReported])),
      );
      expect(find.textContaining(DamagesCopy.yourLiability), findsNothing);
    });

    testWidgets('a card opens its report and the button disputes', (
      tester,
    ) async {
      int? opened;
      DamageReport? disputed;
      await pumpPhoneWidget(
        tester,
        _screen(
          DamageListViewState(damages: [damageCharged]),
          onOpen: (id) => opened = id,
          onDispute: (damage) => disputed = damage,
        ),
      );
      await tester.tap(find.text(DamagesCopy.disputeCharge));
      expect(disputed?.id, 2201);
      expect(opened, isNull);
      await tester.tap(find.text('Toyota Corolla (34 ABC 101)'));
      expect(opened, 2201);
    });

    testWidgets('Try again calls the retry callback', (tester) async {
      var retries = 0;
      await pumpPhoneWidget(
        tester,
        _screen(
          const DamageListViewState(status: DamageListStatus.failure),
          onRetry: () => retries++,
        ),
      );
      await tester.tap(find.text(DamagesCopy.tryAgain));
      expect(retries, 1);
    });

    testWidgets('the plate alone labels a car without a name', (tester) async {
      await pumpPhoneWidget(
        tester,
        _screen(
          DamageListViewState(
            damages: [
              DamageReport(
                id: 1,
                rentalId: 2,
                carId: 3,
                carLicensePlate: '35 XYZ 999',
                description: 'Scuff',
                category: DamageCategory.scratch,
                status: DamageStatus.reported,
                reportedAt: DateTime(2027, 3, 1),
              ),
            ],
          ),
        ),
      );
      expect(find.text('35 XYZ 999'), findsOneWidget);
    });
  });

  group('stress', () {
    final longText = List.filled(30, 'Long description without end').join(' ');
    final heavy = DamageReport(
      id: 9223372036854775,
      rentalId: 9223372036854775,
      carId: 1,
      carLicensePlate: 'ZZ' * 20,
      car: DamageCar(
        brand: 'Bartholomew' * 3,
        model: 'Extended Range Touring Edition' * 2,
        licensePlate: 'ZZ' * 20,
      ),
      description: longText,
      category: DamageCategory.mechanicalDamage,
      severity: DamageSeverity.totalLoss,
      status: DamageStatus.underAssessment,
      reportedAt: DateTime(2027, 12, 31),
      currency: 'TRY',
      customerLiability: 98765432109.87,
    );
    for (final scale in const [1.0, 2.0]) {
      for (final dark in const [false, true]) {
        testWidgets('heavy card $scale $dark', (tester) async {
          await pumpPhoneWidget(
            tester,
            _screen(DamageListViewState(damages: [heavy, damageCharged])),
            textScale: scale,
            dark: dark,
            height: 3000,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
