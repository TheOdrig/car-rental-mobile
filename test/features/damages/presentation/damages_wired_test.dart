import 'dart:async';

import 'package:car_rental_mobile/src/dev_gallery/damage_fixture_data.dart';
import 'package:car_rental_mobile/src/features/damages/application/damage_detail_cubit.dart';
import 'package:car_rental_mobile/src/features/damages/application/damage_dispute_cubit.dart';
import 'package:car_rental_mobile/src/features/damages/application/damage_list_cubit.dart';
import 'package:car_rental_mobile/src/features/damages/application/damages_changes.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_failure.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_detail_page.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_dispute_page.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_list_page.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_photo_viewer.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_widgets.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damages_copy.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/secure_image_view.dart';
import 'package:car_rental_mobile/src/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_damage_repository.dart';
import '../../../support/fake_secure_image_loader.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  double height = 844,
}) async {
  tester.view.physicalSize = Size(390, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: child));
  await tester.pumpAndSettle();
}

void _resume(WidgetTester tester) {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

void main() {
  late FakeDamageRepository repo;
  late FakeSecureImageLoader loader;
  late DamagesChanges changes;

  setUp(() {
    repo = FakeDamageRepository();
    loader = FakeSecureImageLoader();
    changes = DamagesChanges();
  });

  group('DamageListPage DMG-01', () {
    Future<DamageListCubit> open(
      WidgetTester tester, {
      void Function(int)? onOpen,
      void Function(int)? onDispute,
    }) async {
      final cubit = DamageListCubit(repository: repo, changes: changes);
      unawaited(cubit.load());
      await _pump(
        tester,
        BlocProvider.value(
          value: cubit,
          child: DamageListPage(
            onBack: () {},
            onOpenDamage: onOpen ?? (_) {},
            onDispute: onDispute ?? (_) {},
          ),
        ),
      );
      return cubit;
    }

    testWidgets('shows the reports and only CHARGED can be disputed', (
      tester,
    ) async {
      repo.onMine = () async => [damageCharged, damageDisputed];
      int? opened;
      int? disputed;

      await open(
        tester,
        onOpen: (id) => opened = id,
        onDispute: (id) => disputed = id,
      );

      expect(find.text(DamagesCopy.listDescription), findsOneWidget);
      expect(find.text(DamagesCopy.disputeCharge), findsOneWidget);

      await tester.tap(find.text(DamagesCopy.disputeCharge));
      expect(disputed, damageCharged.id);
      await tester.tap(find.text('Toyota Corolla (34 ABC 101)'));
      expect(opened, damageCharged.id);
    });

    testWidgets('an empty list shows the empty state', (tester) async {
      await open(tester);

      expect(find.text(DamagesCopy.emptyTitle), findsOneWidget);
    });

    testWidgets('an error shows Try again and reloads', (tester) async {
      repo.onMine = () => Future.error(const DamageNetworkFailure());
      await open(tester);
      expect(find.text(DamagesCopy.listErrorTitle), findsOneWidget);

      repo.onMine = () async => [damageCharged];
      await tester.tap(find.text(DamagesCopy.tryAgain));
      await tester.pumpAndSettle();

      expect(find.text(DamagesCopy.listErrorTitle), findsNothing);
      expect(find.text(DamagesCopy.disputeCharge), findsOneWidget);
    });

    testWidgets('resuming the app refreshes the list', (tester) async {
      repo.onMine = () async => [damageCharged];
      await open(tester);
      expect(repo.mineCalls, 1);

      _resume(tester);
      await tester.pumpAndSettle();

      expect(repo.mineCalls, 2);
    });
  });

  group('DamageDetailPage DMG-01 DMG-03', () {
    Future<DamageDetailCubit> open(
      WidgetTester tester, {
      VoidCallback? onDispute,
      void Function(int)? onOpenRental,
    }) async {
      final cubit = DamageDetailCubit(
        repository: repo,
        changes: changes,
        damageId: damageCharged.id,
      );
      unawaited(cubit.load());
      await _pump(
        tester,
        BlocProvider.value(
          value: cubit,
          child: DamageDetailPage(
            imageBuilder: secureImageBuilder(loader),
            onBack: () {},
            onDispute: onDispute ?? () {},
            onOpenRental: onOpenRental ?? (_) {},
          ),
        ),
        height: 1800,
      );
      return cubit;
    }

    testWidgets(
      'D-31 photos load through the secure seam in a two-column grid',
      (tester) async {
        repo.onDamage = (_) async => damageCharged;

        await open(tester);

        expect(find.byType(DamagePhotoTile), findsNWidgets(3));
        expect(loader.loads, hasLength(3));
        expect(
          loader.loads.every(
            (url) => url.startsWith('/api/v1/files/damage-photos/'),
          ),
          isTrue,
        );
        final first = tester.getTopLeft(find.byType(DamagePhotoTile).at(0));
        final second = tester.getTopLeft(find.byType(DamagePhotoTile).at(1));
        final third = tester.getTopLeft(find.byType(DamagePhotoTile).at(2));
        expect(second.dy, first.dy);
        expect(second.dx, greaterThan(first.dx));
        expect(third.dy, greaterThan(first.dy));
      },
    );

    testWidgets('D-31 a tap opens the full-screen viewer with pinch zoom', (
      tester,
    ) async {
      repo.onDamage = (_) async => damageCharged;
      await open(tester);

      await tester.tap(find.byType(DamagePhotoTile).first);
      await tester.pumpAndSettle();

      final viewer = tester.widget<InteractiveViewer>(
        find.byType(InteractiveViewer),
      );
      expect(viewer.maxScale, greaterThan(1));
      expect(viewer.minScale, 1);
      expect(find.text('front-bumper-1.jpg'), findsOneWidget);
      final image = tester.widget<Image>(find.byType(Image));
      expect(image.fit, BoxFit.contain);

      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      expect(find.byType(DamagePhotoViewer), findsNothing);
    });

    testWidgets('DMG-03 a failed photo shows the broken tile, the rest load', (
      tester,
    ) async {
      repo.onDamage = (_) async => damageCharged;
      loader.onLoad = (url) => url == damageCharged.photos[1].url
          ? Future.error(StateError('404'))
          : Future.value(tinyPng);

      await open(tester);

      expect(find.byType(DamagePhotoTile), findsNWidgets(3));
      expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
      expect(find.byType(Image), findsNWidgets(2));
    });

    testWidgets('a CHARGED report offers Dispute Charge, others do not', (
      tester,
    ) async {
      repo.onDamage = (_) async => damageCharged;
      var disputed = 0;
      await open(tester, onDispute: () => disputed++);

      await tester.tap(find.text(DamagesCopy.disputeCharge));
      expect(disputed, 1);

      repo.onDamage = (_) async => damageDisputed;
      changes.notify();
      await tester.pumpAndSettle();
      expect(find.text(DamagesCopy.disputeCharge), findsNothing);
      expect(find.text(DamagesCopy.disputeOpenTitle), findsOneWidget);
    });

    testWidgets('the rental link opens the rental', (tester) async {
      repo.onDamage = (_) async => damageCharged;
      int? rental;
      await open(tester, onOpenRental: (id) => rental = id);

      await tester.tap(find.text('CR-001041'));

      expect(rental, damageCharged.rentalId);
    });

    testWidgets('not found and error states have their own actions', (
      tester,
    ) async {
      repo.onDamage = (_) => Future.error(const DamageNotFoundFailure());
      await open(tester);
      expect(find.text(DamagesCopy.notFoundTitle), findsOneWidget);

      repo.onDamage = (_) => Future.error(const DamageNetworkFailure());
      await open(tester);
      expect(find.text(DamagesCopy.detailErrorTitle), findsOneWidget);

      repo.onDamage = (_) async => damageCharged;
      await tester.tap(find.text(DamagesCopy.tryAgain));
      await tester.pumpAndSettle();
      expect(find.text(DamagesCopy.detailErrorTitle), findsNothing);
    });

    testWidgets('resuming the app re-reads the report', (tester) async {
      repo.onDamage = (_) async => damageCharged;
      await open(tester);
      expect(repo.damageCalls, 1);

      _resume(tester);
      await tester.pumpAndSettle();

      expect(repo.damageCalls, 2);
    });
  });

  group('DamageDisputePage DMG-02', () {
    Future<void> open(WidgetTester tester, {VoidCallback? onDone}) async {
      final cubit = DamageDisputeCubit(
        repository: repo,
        changes: changes,
        damageId: 2201,
      );
      await _pump(
        tester,
        BlocProvider.value(
          value: cubit,
          child: DamageDisputePage(onCancel: () {}, onDone: onDone ?? () {}),
        ),
      );
    }

    testWidgets('a blank reason is blocked with the web message', (
      tester,
    ) async {
      await open(tester);

      await tester.enterText(find.byType(TextField).first, '   ');
      await tester.tap(find.text(DamagesCopy.submit));
      await tester.pumpAndSettle();

      expect(find.text(DamagesCopy.reasonRequired), findsOneWidget);
      expect(repo.disputes, isEmpty);
    });

    testWidgets('a success shows the banner and the way back', (tester) async {
      var done = 0;
      await open(tester, onDone: () => done++);

      await tester.enterText(find.byType(TextField).first, 'Worn tire');
      await tester.enterText(find.byType(TextField).last, 'See photos');
      await tester.tap(find.text(DamagesCopy.submit));
      await tester.pumpAndSettle();

      expect(repo.disputes.single, (2201, 'Worn tire', 'See photos'));
      expect(find.text(DamagesCopy.disputeSubmitted), findsOneWidget);
      await tester.tap(find.text(DamagesProposedCopy.backToReport));
      expect(done, 1);
    });

    testWidgets('D-33 a refusal shows the failure title and the API message', (
      tester,
    ) async {
      repo.onDispute = (_, _, _) => Future.error(
        const DamageDisputeRejectedFailure(
          message: 'Cannot create dispute in current status: DISPUTED',
        ),
      );
      await open(tester);

      await tester.enterText(find.byType(TextField).first, 'Worn tire');
      await tester.tap(find.text(DamagesCopy.submit));
      await tester.pumpAndSettle();

      expect(find.text(DamagesCopy.disputeFailed), findsOneWidget);
      expect(
        find.text('Cannot create dispute in current status: DISPUTED'),
        findsOneWidget,
      );
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        'Worn tire',
      );
    });

    testWidgets('a server error shows the generic message and keeps the form', (
      tester,
    ) async {
      repo.onDispute = (_, _, _) =>
          Future.error(const DamageUnknownFailure(statusCode: 500));
      await open(tester);

      await tester.enterText(find.byType(TextField).first, 'Worn tire');
      await tester.tap(find.text(DamagesCopy.submit));
      await tester.pumpAndSettle();

      expect(find.text(DamagesCopy.disputeFailed), findsOneWidget);
      expect(find.text(DamagesCopy.unexpectedError), findsOneWidget);
    });
  });
}
