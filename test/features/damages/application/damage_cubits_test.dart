import 'dart:async';

import 'package:car_rental_mobile/src/dev_gallery/damage_fixture_data.dart';
import 'package:car_rental_mobile/src/features/damages/application/damage_detail_cubit.dart';
import 'package:car_rental_mobile/src/features/damages/application/damage_dispute_cubit.dart';
import 'package:car_rental_mobile/src/features/damages/application/damage_list_cubit.dart';
import 'package:car_rental_mobile/src/features/damages/application/damages_changes.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_failure.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_damage_repository.dart';

void main() {
  late FakeDamageRepository repo;
  late DamagesChanges changes;
  late int notifications;

  setUp(() {
    repo = FakeDamageRepository();
    changes = DamagesChanges();
    notifications = 0;
    changes.stream.listen((_) => notifications++);
  });

  group('DMG-01 DamageListCubit', () {
    test('loads the list', () async {
      repo.onMine = () async => [damageCharged, damageDisputed];
      final cubit = DamageListCubit(repository: repo, changes: changes);

      await cubit.load();

      expect(cubit.state.phase, DamageListPhase.ready);
      expect(cubit.state.damages.map((d) => d.id), [
        damageCharged.id,
        damageDisputed.id,
      ]);
    });

    test('an empty list is ready and empty', () async {
      final cubit = DamageListCubit(repository: repo, changes: changes);

      await cubit.load();

      expect(cubit.state.phase, DamageListPhase.ready);
      expect(cubit.state.damages, isEmpty);
    });

    test('a failure shows the error and Try again reloads', () async {
      repo.onMine = () => Future.error(const DamageNetworkFailure());
      final cubit = DamageListCubit(repository: repo, changes: changes);

      await cubit.load();
      expect(cubit.state.phase, DamageListPhase.failure);

      repo.onMine = () async => [damageCharged];
      await cubit.load();
      expect(cubit.state.phase, DamageListPhase.ready);
    });

    test('a silent refresh failure keeps the list on screen', () async {
      repo.onMine = () async => [damageCharged];
      final cubit = DamageListCubit(repository: repo, changes: changes);
      await cubit.load();

      repo.onMine = () => Future.error(const DamageNetworkFailure());
      await cubit.refresh();

      expect(cubit.state.phase, DamageListPhase.ready);
      expect(cubit.state.damages, hasLength(1));
    });

    test('a change signal reloads the list', () async {
      repo.onMine = () async => [damageCharged];
      final cubit = DamageListCubit(repository: repo, changes: changes);
      await cubit.load();

      repo.onMine = () async => [damageDisputed];
      changes.notify();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.damages.single.id, damageDisputed.id);
    });
  });

  group('DMG-01 DamageDetailCubit', () {
    test('loads one damage', () async {
      repo.onDamage = (_) async => damageCharged;
      final cubit = DamageDetailCubit(
        repository: repo,
        changes: changes,
        damageId: damageCharged.id,
      );

      await cubit.load();

      expect(cubit.state.phase, DamageDetailPhase.ready);
      expect(cubit.state.damage?.id, damageCharged.id);
    });

    test('a 404 is not found and other errors are failures', () async {
      repo.onDamage = (_) => Future.error(const DamageNotFoundFailure());
      final cubit = DamageDetailCubit(
        repository: repo,
        changes: changes,
        damageId: 1,
      );

      await cubit.load();
      expect(cubit.state.phase, DamageDetailPhase.notFound);

      repo.onDamage = (_) => Future.error(const DamageNetworkFailure());
      await cubit.load();
      expect(cubit.state.phase, DamageDetailPhase.failure);
    });

    test('a refresh failure keeps the report on screen', () async {
      repo.onDamage = (_) async => damageCharged;
      final cubit = DamageDetailCubit(
        repository: repo,
        changes: changes,
        damageId: damageCharged.id,
      );
      await cubit.load();

      repo.onDamage = (_) => Future.error(const DamageNetworkFailure());
      await cubit.refresh();

      expect(cubit.state.phase, DamageDetailPhase.ready);
    });

    test('a change signal re-reads the report', () async {
      repo.onDamage = (_) async => damageCharged;
      final cubit = DamageDetailCubit(
        repository: repo,
        changes: changes,
        damageId: damageCharged.id,
      );
      await cubit.load();

      repo.onDamage = (_) async => damageDisputed;
      changes.notify();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.damage?.id, damageDisputed.id);
    });
  });

  group('DMG-02 DamageDisputeCubit', () {
    DamageDisputeCubit cubit() =>
        DamageDisputeCubit(repository: repo, changes: changes, damageId: 2201);

    test('only CHARGED can be disputed', () {
      expect(canDisputeDamage(damageCharged.status), isTrue);
      for (final damage in [
        damageReported,
        damageUnderAssessment,
        damageAssessed,
        damageDisputed,
        damageResolved,
      ]) {
        expect(
          canDisputeDamage(damage.status),
          isFalse,
          reason: '${damage.status}',
        );
      }
    });

    test(
      'a blank reason and long comments are blocked on the device',
      () async {
        final c = cubit();

        await c.submit(reason: '   ', comments: 'c' * 1001);

        expect(repo.disputes, isEmpty);
        expect(c.state.issues.reason, DisputeIssue.reasonRequired);
        expect(c.state.issues.comments, DisputeIssue.commentsTooLong);
      },
    );

    test('a reason over 500 characters is blocked', () async {
      final c = cubit();

      await c.submit(reason: 'r' * 501, comments: '');

      expect(c.state.issues.reason, DisputeIssue.reasonTooLong);
      expect(repo.disputes, isEmpty);
    });

    test('a 201 succeeds and tells the open screens to re-read', () async {
      final c = cubit();

      await c.submit(reason: 'Worn tire', comments: 'See photos');
      await Future<void>.delayed(Duration.zero);

      expect(repo.disputes.single, (2201, 'Worn tire', 'See photos'));
      expect(c.state.phase, DisputePhase.succeeded);
      expect(notifications, 1);
    });

    test('D-33 a refused status shows the API message and re-reads', () async {
      repo.onDispute = (_, _, _) => Future.error(
        const DamageDisputeRejectedFailure(
          message: 'Cannot create dispute in current status: DISPUTED',
        ),
      );
      final c = cubit();

      await c.submit(reason: 'Worn tire', comments: '');
      await Future<void>.delayed(Duration.zero);

      expect(c.state.phase, DisputePhase.idle);
      expect(c.state.failed, isTrue);
      expect(
        c.state.message,
        'Cannot create dispute in current status: DISPUTED',
      );
      expect(notifications, 1);
    });

    test('a 5xx fails with the generic message and no re-read', () async {
      repo.onDispute = (_, _, _) =>
          Future.error(const DamageUnknownFailure(statusCode: 500));
      final c = cubit();

      await c.submit(reason: 'Worn tire', comments: '');
      await Future<void>.delayed(Duration.zero);

      expect(c.state.failed, isTrue);
      expect(c.state.message, isNull);
      expect(notifications, 0);
      expect(repo.damageCalls, 0);
    });

    test('an uncertain write is not retried and reconciles as sent', () async {
      repo.onDispute = (_, _, _) =>
          Future.error(const DamageUncertainFailure());
      repo.onDamage = (_) async => damageDisputed;
      final c = cubit();

      await c.submit(reason: 'Worn tire', comments: '');
      await Future<void>.delayed(Duration.zero);

      expect(repo.disputes, hasLength(1));
      expect(repo.damageCalls, 1);
      expect(c.state.phase, DisputePhase.succeeded);
      expect(notifications, 1);
    });

    test('an uncertain write that did not land fails and re-reads', () async {
      repo.onDispute = (_, _, _) =>
          Future.error(const DamageUncertainFailure());
      repo.onDamage = (_) async => damageCharged;
      final c = cubit();

      await c.submit(reason: 'Worn tire', comments: '');
      await Future<void>.delayed(Duration.zero);

      expect(repo.disputes, hasLength(1));
      expect(c.state.phase, DisputePhase.idle);
      expect(c.state.failed, isTrue);
      expect(notifications, 1);
    });

    test('an uncertain write with an unreadable report fails', () async {
      repo.onDispute = (_, _, _) =>
          Future.error(const DamageUncertainFailure());
      repo.onDamage = (_) => Future.error(const DamageNetworkFailure());
      final c = cubit();

      await c.submit(reason: 'Worn tire', comments: '');

      expect(c.state.failed, isTrue);
      expect(repo.disputes, hasLength(1));
    });

    test('a second submit while one is in flight is ignored', () async {
      final gate = Completer<void>();
      repo.onDispute = (_, _, _) => gate.future;
      final c = cubit();

      final first = c.submit(reason: 'Worn tire', comments: '');
      await c.submit(reason: 'Worn tire', comments: '');
      gate.complete();
      await first;

      expect(repo.disputes, hasLength(1));
    });

    test('a finished dispute cannot be submitted again', () async {
      final c = cubit();
      await c.submit(reason: 'Worn tire', comments: '');

      await c.submit(reason: 'Again', comments: '');

      expect(repo.disputes, hasLength(1));
    });

    test('after a failure the same form can be sent again', () async {
      repo.onDispute = (_, _, _) =>
          Future.error(const DamageUnknownFailure(statusCode: 500));
      final c = cubit();
      await c.submit(reason: 'Worn tire', comments: '');

      repo.onDispute = null;
      await c.submit(reason: 'Worn tire', comments: '');

      expect(repo.disputes, hasLength(2));
      expect(c.state.phase, DisputePhase.succeeded);
    });
  });
}
