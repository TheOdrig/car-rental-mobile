import 'package:car_rental_mobile/src/dev_gallery/cases/damage-dispute/fixtures.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_dispute_screen.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damages_copy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/phone_harness.dart';

final _expected = <String, List<String>>{
  'default': [
    DamagesCopy.disputeScreenTitle,
    DamagesCopy.disputeDescription,
    DamagesCopy.reasonLabel,
    DamagesCopy.reasonPlaceholder,
    DamagesCopy.commentsLabel,
  ],
  'filled': [DamagesCopy.disputeScreenTitle],
  'validation': [DamagesCopy.reasonRequired],
  'submitting': [DamagesCopy.disputeScreenTitle],
  'conflict': [
    DamagesCopy.disputeFailed,
    'Cannot create dispute in current status: DISPUTED',
  ],
  'failed': [DamagesCopy.disputeFailed, 'An unexpected error occurred'],
  'success': [DamagesCopy.disputeSubmitted, DamagesProposedCopy.backToReport],
};

DamageDisputeScreen _screen(
  DamageDisputeViewState state, {
  ValueChanged<DamageDisputeFormData>? onSubmit,
  VoidCallback? onCancel,
  VoidCallback? onDone,
}) {
  return DamageDisputeScreen(
    state: state,
    onCancel: onCancel ?? () {},
    onSubmit: onSubmit ?? (_) {},
    onDone: onDone ?? () {},
  );
}

void main() {
  defineStateRenderTests(damageDisputeScreen, _expected);

  group('DMG-02 validation', () {
    test('an empty or blank reason is required', () {
      for (final reason in ['', '   ']) {
        expect(
          validateDispute(DamageDisputeFormData(reason: reason)).reason,
          DamagesCopy.reasonRequired,
        );
      }
    });

    test('the reason limit is 500 and the comments limit is 1000', () {
      expect(
        validateDispute(DamageDisputeFormData(reason: 'a' * 500)).isEmpty,
        isTrue,
      );
      expect(
        validateDispute(DamageDisputeFormData(reason: 'a' * 501)).reason,
        DamagesCopy.reasonTooLong,
      );
      expect(
        validateDispute(
          DamageDisputeFormData(reason: 'a', comments: 'b' * 1000),
        ).isEmpty,
        isTrue,
      );
      expect(
        validateDispute(
          DamageDisputeFormData(reason: 'a', comments: 'b' * 1001),
        ).comments,
        DamagesCopy.commentsTooLong,
      );
    });
  });

  group('DMG-02 form', () {
    testWidgets('Submit sends both typed values', (tester) async {
      DamageDisputeFormData? sent;
      await pumpPhoneWidget(
        tester,
        _screen(const DamageDisputeViewState(), onSubmit: (f) => sent = f),
        height: 1400,
      );
      await tester.enterText(find.byType(TextField).at(0), 'Already worn');
      await tester.enterText(find.byType(TextField).at(1), 'See photos');
      await tester.tap(find.text(DamagesCopy.submit));
      expect(sent?.reason, 'Already worn');
      expect(sent?.comments, 'See photos');
    });

    testWidgets('Cancel and the close button leave the screen', (tester) async {
      var cancels = 0;
      await pumpPhoneWidget(
        tester,
        _screen(const DamageDisputeViewState(), onCancel: () => cancels++),
        height: 1400,
      );
      await tester.tap(find.text(DamagesCopy.cancel));
      await tester.tap(find.byType(CloseButton));
      expect(cancels, 2);
    });

    testWidgets('everything is locked while submitting', (tester) async {
      await pumpPhoneWidget(
        tester,
        _screen(
          const DamageDisputeViewState(phase: DamageDisputePhase.submitting),
        ),
        height: 1400,
      );
      for (final field in tester.widgetList<TextField>(
        find.byType(TextField),
      )) {
        expect(field.enabled, isFalse);
      }
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      expect(
        tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
        isNull,
      );
    });

    testWidgets('the success state replaces the form', (tester) async {
      var done = 0;
      await pumpPhoneWidget(
        tester,
        _screen(
          const DamageDisputeViewState(phase: DamageDisputePhase.succeeded),
          onDone: () => done++,
        ),
      );
      expect(find.byType(TextField), findsNothing);
      await tester.tap(find.text(DamagesProposedCopy.backToReport));
      expect(done, 1);
    });

    testWidgets('validation errors sit under their fields', (tester) async {
      await pumpPhoneWidget(
        tester,
        Builder(builder: damageDisputeScreen.stateOf('validation').builder),
        height: 2400,
      );
      expect(find.text(DamagesCopy.reasonRequired), findsOneWidget);
      expect(find.text(DamagesCopy.commentsTooLong), findsOneWidget);
    });
  });

  group('stress', () {
    for (final scale in const [1.0, 2.0]) {
      for (final dark in const [false, true]) {
        testWidgets('long error and text $scale $dark', (tester) async {
          await pumpPhoneWidget(
            tester,
            DamageDisputeScreen(
              state: DamageDisputeViewState(
                failureMessage: 'Cannot create dispute: ${'x' * 300}',
                reasonError: 'r' * 200,
                commentsError: 'c' * 200,
              ),
              onCancel: () {},
              onSubmit: (_) {},
              onDone: () {},
              initialForm: DamageDisputeFormData(
                reason: 'long ' * 200,
                comments: 'note ' * 300,
              ),
            ),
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
