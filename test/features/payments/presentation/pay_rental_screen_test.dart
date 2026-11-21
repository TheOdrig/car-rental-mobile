import 'package:car_rental_mobile/src/dev_gallery/cases/pay-rental/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/payment_fixture_data.dart';
import 'package:car_rental_mobile/src/features/payments/presentation/pay_rental_screen.dart';
import 'package:car_rental_mobile/src/features/payments/presentation/pay_rental_view_state.dart';
import 'package:car_rental_mobile/src/features/payments/presentation/payments_copy.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rentals_copy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/phone_harness.dart';

const _heading = 'Pay for rental CR-001041';

final _expected = <String, List<String>>{
  'default': [
    _heading,
    PaymentsCopy.amountToAuthorize,
    r'$356.00',
    'Pay by Mar 11, 2027, 6:00 PM',
  ],
  'preparing': [_heading, PaymentsCopy.preparing],
  'processing': [_heading, PaymentsCopy.authorizing],
  'authorized': [
    _heading,
    PaymentsCopy.authorizedTitle,
    PaymentsCopy.authorizedMessage,
    PaymentsCopy.viewRental,
  ],
  'authorized-stub': [PaymentsCopy.authorizedTitle],
  'confirming': [
    PaymentsCopy.confirmingTitle,
    PaymentsCopy.confirmingMessage,
    PaymentsCopy.refreshStatus,
    PaymentsCopy.viewRental,
  ],
  'status-unreachable': [
    PaymentsCopy.unavailableTitle,
    PaymentsProposedCopy.statusUnreachable,
    PaymentsCopy.refreshStatus,
  ],
  'failed': [
    PaymentsCopy.failedTitle,
    'Your card was declined.',
    PaymentsCopy.tryAgain,
  ],
  'sheet-error': [PaymentsCopy.amountToAuthorize, 'Your card was declined.'],
  'sheet-dismissed': [
    PaymentsCopy.amountToAuthorize,
    PaymentsProposedCopy.sheetDismissed,
  ],
  'attempt-cancelled': [
    PaymentsCopy.attemptCancelledTitle,
    PaymentsCopy.attemptCancelledMessage,
    PaymentsCopy.payAgain,
  ],
  'window-not-open': [
    PaymentsCopy.windowNotOpenTitle,
    'Payment opens on Mar 15, 2027.',
    PaymentsCopy.viewRental,
  ],
  'deadline-passed': [PaymentsCopy.deadlineTitle, PaymentsCopy.deadlineMessage],
  'not-confirmed': [
    PaymentsCopy.notConfirmedTitle,
    PaymentsCopy.notConfirmedMessage,
  ],
  'already-paid': [PaymentsCopy.settledTitle, PaymentsCopy.settledMessage],
  'rental-cancelled': [
    PaymentsCopy.rentalCancelledTitle,
    PaymentsCopy.rentalCancelledMessage,
  ],
  'not-found': [
    PaymentsCopy.notFoundTitle,
    PaymentsCopy.notFoundMessage,
    PaymentsCopy.myRentals,
  ],
  'unavailable': [
    PaymentsCopy.unavailableTitle,
    PaymentsCopy.unavailableMessage,
    PaymentsCopy.tryAgain,
  ],
  'rate-limited': [
    'Too many attempts. Please try again in 30 seconds.',
    PaymentsCopy.tryAgain,
  ],
  'config-missing': [
    PaymentsCopy.configMissingTitle,
    PaymentsCopy.configMissingMessage,
  ],
};

PayRentalScreen _screen(
  PayRentalViewState state, {
  VoidCallback? onPay,
  VoidCallback? onTryAgain,
  VoidCallback? onRefreshStatus,
}) {
  return PayRentalScreen(
    state: state,
    onBack: () {},
    onPay: onPay ?? () {},
    onTryAgain: onTryAgain ?? () {},
    onRefreshStatus: onRefreshStatus ?? () {},
    onViewRental: () {},
    onMyRentals: () {},
  );
}

void main() {
  defineStateRenderTests(payRentalScreen, _expected);

  group('behaviour', () {
    testWidgets('Pay opens the sheet through the callback', (tester) async {
      var calls = 0;
      await pumpPhoneWidget(
        tester,
        _screen(payReady(), onPay: () => calls++),
        height: 3000,
      );
      await tester.tap(find.text(r'Pay $356.00'));
      expect(calls, 1);
    });

    testWidgets('the button is locked while the sheet is open', (tester) async {
      await pumpPhoneWidget(
        tester,
        _screen(payReady(sheetOpen: true)),
        height: 3000,
      );
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
      expect(find.text(PaymentsCopy.processingButton), findsOneWidget);
    });

    testWidgets('the uncertain state offers Refresh status and no Pay', (
      tester,
    ) async {
      var refreshes = 0;
      await pumpPhoneWidget(
        tester,
        _screen(
          PayRentalViewState(
            rentalId: 1041,
            phase: PayRentalPhase.confirming,
            amount: 356,
            currency: 'USD',
          ),
          onRefreshStatus: () => refreshes++,
        ),
      );
      expect(find.textContaining('Pay \$'), findsNothing);
      expect(find.text(PaymentsCopy.payAgain), findsNothing);
      await tester.tap(find.text(PaymentsCopy.refreshStatus));
      expect(refreshes, 1);
    });

    testWidgets('the authorized screen says authorized, never charged', (
      tester,
    ) async {
      await pumpPhoneWidget(
        tester,
        Builder(builder: payRentalScreen.stateOf('authorized').builder),
        height: 3000,
      );
      expect(find.textContaining('authorized'), findsWidgets);
      expect(find.textContaining('has been charged'), findsNothing);
      expect(find.textContaining('You were charged'), findsNothing);
    });

    testWidgets('the demo notice is shown while paying', (tester) async {
      for (final id in [
        'default',
        'preparing',
        'failed',
        'attempt-cancelled',
      ]) {
        await pumpPhoneWidget(
          tester,
          Builder(builder: payRentalScreen.stateOf(id).builder),
        );
        expect(find.byType(DemoNotice), findsOneWidget, reason: id);
      }
    });

    testWidgets('the demo notice is hidden on settled and blocked states', (
      tester,
    ) async {
      for (final id in ['authorized', 'processing', 'deadline-passed']) {
        await pumpPhoneWidget(
          tester,
          Builder(builder: payRentalScreen.stateOf(id).builder),
        );
        expect(find.byType(DemoNotice), findsNothing, reason: id);
      }
    });

    testWidgets('a rate limit without seconds uses the generic text', (
      tester,
    ) async {
      await pumpPhoneWidget(
        tester,
        _screen(
          PayRentalViewState(
            rentalId: 1041,
            phase: PayRentalPhase.blocked,
            block: PayRentalBlock.rateLimited,
          ),
        ),
      );
      expect(find.text(RentalsCopy.rateLimitedGeneric), findsOneWidget);
    });
  });

  group('stress', () {
    final longReason = List.filled(
      12,
      'Your card was declined because the issuer refused the authorization.',
    ).join(' ');
    final cases = <String, PayRentalViewState>{
      'huge amount': PayRentalViewState(
        rentalId: 9223372036854775,
        phase: PayRentalPhase.ready,
        amount: 98765432109.87,
        currency: 'TRY',
        payBy: DateTime(2027, 12, 31, 23, 59),
        inlineError: longReason,
        sheetDismissed: true,
      ),
      'long failure': PayRentalViewState(
        rentalId: 1041,
        phase: PayRentalPhase.failed,
        failureReason: longReason,
      ),
      'long rental id': PayRentalViewState(
        rentalId: 9223372036854775,
        phase: PayRentalPhase.blocked,
        block: PayRentalBlock.windowNotOpen,
        opensOn: DateTime(2027, 12, 31),
      ),
    };
    for (final scale in const [1.0, 1.5]) {
      for (final dark in const [false, true]) {
        cases.forEach((name, state) {
          testWidgets('$name $scale $dark', (tester) async {
            await pumpPhoneWidget(
              tester,
              _screen(state),
              textScale: scale,
              dark: dark,
              height: 4000,
            );
            expect(tester.takeException(), isNull);
          });
        });
        for (final phase in PayRentalPhase.values) {
          testWidgets('${phase.name} on a small phone $scale $dark', (
            tester,
          ) async {
            await pumpPhoneWidget(
              tester,
              _screen(
                PayRentalViewState(
                  rentalId: 1041,
                  phase: phase,
                  amount: 356,
                  currency: 'USD',
                  block: PayRentalBlock.unavailable,
                ),
              ),
              textScale: scale,
              dark: dark,
              height: 600,
            );
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  });
}
