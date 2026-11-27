import 'package:car_rental_mobile/src/dev_gallery/cases/rental-list/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/cases/rental-request/fixtures.dart';
import 'package:car_rental_mobile/src/dev_gallery/damage_fixture_data.dart';
import 'package:car_rental_mobile/src/dev_gallery/profile_fixture_data.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_filters.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/car_sort.dart';
import 'package:car_rental_mobile/src/features/catalog/domain/price_preview.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/booking_card.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/car_list_screen.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_copy.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_dispute_screen.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_photo_viewer.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damages_copy.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental.dart';
import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/phone_harness.dart';

void main() {
  group('damage photo viewer', () {
    final photos = damageWithPhotos('qa').photos;

    Future<void> open(WidgetTester tester) {
      return pumpPhoneWidget(
        tester,
        DamagePhotoViewer(photos: photos, imageBuilder: fixtureImageBuilder),
      );
    }

    testWidgets('shows the file name title and a counter', (tester) async {
      await open(tester);
      expect(find.text(photos.first.fileName), findsOneWidget);
      expect(find.text(DamagesCopy.photoCounter(1, 3)), findsOneWidget);
    });

    testWidgets('a horizontal swipe pages to the next photo', (tester) async {
      await open(tester);
      await tester.fling(find.byType(PageView), const Offset(-400, 0), 1500);
      await tester.pumpAndSettle();
      expect(find.text(photos[1].fileName), findsOneWidget);
      expect(find.text(DamagesCopy.photoCounter(2, 3)), findsOneWidget);
    });

    testWidgets('double tap zooms in at the tap point and back out', (
      tester,
    ) async {
      await open(tester);
      final viewer = find.byType(InteractiveViewer);
      double scale() => tester
          .widget<InteractiveViewer>(viewer)
          .transformationController!
          .value
          .getMaxScaleOnAxis();
      expect(scale(), 1);

      final point = tester.getCenter(viewer) + const Offset(60, 40);
      await tester.tapAt(point);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(point);
      await tester.pumpAndSettle();
      expect(scale(), closeTo(damagePhotoDoubleTapScale, 0.01));

      await tester.tapAt(point);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(point);
      await tester.pumpAndSettle();
      expect(scale(), closeTo(1, 0.01));
    });

    testWidgets('reduced motion zooms without an animation', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: DamagePhotoViewer(
            photos: photos,
            imageBuilder: fixtureImageBuilder,
          ),
        ),
      );
      final viewer = find.byType(InteractiveViewer);
      final point = tester.getCenter(viewer);
      await tester.tapAt(point);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(point);
      await tester.pump();
      final zoomed = tester
          .widget<InteractiveViewer>(viewer)
          .transformationController!
          .value
          .getMaxScaleOnAxis();
      await tester.pumpAndSettle();
      expect(zoomed, closeTo(damagePhotoDoubleTapScale, 0.01));
      expect(
        tester
            .widget<InteractiveViewer>(viewer)
            .transformationController!
            .value
            .getMaxScaleOnAxis(),
        closeTo(damagePhotoDoubleTapScale, 0.01),
      );
    });
  });

  group('dispute form', () {
    testWidgets('the reason error follows the text after the first submit', (
      tester,
    ) async {
      var submitted = 0;
      await pumpPhoneWidget(
        tester,
        DamageDisputeScreen(
          state: const DamageDisputeViewState(
            reasonError: DamagesCopy.reasonRequired,
          ),
          onCancel: () {},
          onSubmit: (_) => submitted++,
          onDone: () {},
        ),
        height: 1400,
      );
      await tester.tap(find.text(DamagesCopy.submit));
      await tester.pump();
      expect(submitted, 1);
      expect(find.text(DamagesCopy.reasonRequired), findsOneWidget);

      await tester.enterText(
        find.byType(TextField).first,
        'The scratch was there',
      );
      await tester.pumpAndSettle();
      expect(find.text(DamagesCopy.reasonRequired), findsNothing);

      await tester.enterText(find.byType(TextField).first, '');
      await tester.pumpAndSettle();
      expect(find.text(DamagesCopy.reasonRequired), findsOneWidget);
    });
  });

  group('car list', () {
    CarListScreen screen() => CarListScreen(
      state: const CarListViewState(),
      onQueryChanged: (_) {},
      onOpenFilters: () {},
      onRemoveFilter: (CarFilterKey _) {},
      onClearFilters: () {},
      onSortChanged: (CarSort _) {},
      onRetry: () {},
      onOpenCar: (_) {},
    );

    testWidgets('the search field has a semantics label', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpPhoneWidget(tester, Scaffold(body: screen()));
      expect(
        find.bySemanticsLabel(CatalogProposedCopy.searchHint),
        findsWidgets,
      );
      handle.dispose();
    });

    testWidgets('closing the sort menu does not refocus the search field', (
      tester,
    ) async {
      await pumpPhoneWidget(
        tester,
        Scaffold(
          body: CarListScreen(
            state: const CarListViewState(total: 24),
            onQueryChanged: (_) {},
            onOpenFilters: () {},
            onRemoveFilter: (_) {},
            onClearFilters: () {},
            onSortChanged: (_) {},
            onRetry: () {},
            onOpenCar: (_) {},
          ),
        ),
      );
      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(FocusManager.instance.primaryFocus?.context?.widget, isNotNull);
      final searchFocused = FocusManager.instance.primaryFocus;
      expect(searchFocused, isNotNull);

      await tester.tap(find.byTooltip(CatalogCopy.sortCars));
      await tester.pumpAndSettle();
      await tester.tap(find.text(CatalogCopy.sortPriceAsc).last);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(TextField),
          matching: find.byType(EditableText),
        ),
        findsOneWidget,
      );
      final editable = tester.state<EditableTextState>(
        find.byType(EditableText),
      );
      expect(editable.widget.focusNode.hasFocus, isFalse);
    });

    testWidgets('the list scrolls as slivers with its header', (tester) async {
      await pumpPhoneWidget(tester, Scaffold(body: screen()));
      expect(find.byType(CustomScrollView), findsOneWidget);
    });

    testWidgets('content is capped on a wide landscape screen', (tester) async {
      tester.view.physicalSize = const Size(1200, 500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: screen())));
      final box = tester.getRect(find.byType(TextField));
      expect(box.width, lessThanOrEqualTo(640));
      expect(box.left, greaterThan(200));
    });
  });

  group('rentals', () {
    testWidgets('every tab is reachable in the scrollable tab bar', (
      tester,
    ) async {
      await pumpPhoneWidget(
        tester,
        Builder(builder: rentalListScreen.stateOf('default').builder),
      );
      final scroller = find
          .byWidgetPredicate(
            (w) =>
                w is SingleChildScrollView &&
                w.scrollDirection == Axis.horizontal,
          )
          .first;
      await tester.drag(scroller, const Offset(-400, 0));
      await tester.pumpAndSettle();
      final cancelled = find.textContaining('Cancelled').first;
      expect(tester.getRect(cancelled).right, lessThanOrEqualTo(390));
    });

    test('statuses that wait on the admin are the polled ones', () {
      expect(RentalStatus.requested.waitsOnAdmin, isTrue);
      expect(RentalStatus.confirmed.waitsOnAdmin, isTrue);
      expect(RentalStatus.inUse.waitsOnAdmin, isTrue);
      expect(RentalStatus.returned.waitsOnAdmin, isFalse);
      expect(RentalStatus.cancelled.waitsOnAdmin, isFalse);
    });

    testWidgets('the success page has a way back and respects the inset', (
      tester,
    ) async {
      final success = rentalRequestScreen.states.firstWhere(
        (s) => s.id.contains('success'),
      );
      await pumpPhoneWidget(tester, Builder(builder: success.builder));
      expect(find.byType(CloseButton), findsOneWidget);
      expect(find.byType(SafeArea), findsWidgets);
    });
  });

  group('booking card', () {
    PricePreview preview(double multiplier, bool discount, String pct) {
      return PricePreview(
        basePrice: 100,
        baseTotalPrice: 300,
        finalPrice: 300,
        effectiveDailyPrice: 100,
        totalSavings: 0,
        combinedMultiplier: multiplier,
        rentalDays: 3,
        appliedModifiers: [
          PriceModifier(
            strategyName: 'x',
            description: 'Adjustment',
            multiplier: multiplier,
            isDiscount: discount,
            formattedPercentage: pct,
          ),
        ],
      );
    }

    Color? valueColor(WidgetTester tester, String text) =>
        tester.widget<Text>(find.text(text)).style?.color;

    testWidgets('a zero adjustment is neutral, not amber', (tester) async {
      await pumpPhoneWidget(
        tester,
        Scaffold(
          body: PricePreviewView(
            phase: PricePhase.ready,
            preview: preview(1, false, '+0%'),
            currency: 'USD',
          ),
        ),
      );
      final tokens = Theme.of(tester.element(find.byType(PricePreviewView)))
          .extension<AppTokens>()!;
      expect(valueColor(tester, '+0%'), isNot(tokens.warningSubtleForeground));
    });

    testWidgets('a real surcharge stays amber', (tester) async {
      await pumpPhoneWidget(
        tester,
        Scaffold(
          body: PricePreviewView(
            phase: PricePhase.ready,
            preview: preview(1.1, false, '+10%'),
            currency: 'USD',
          ),
        ),
      );
      final tokens = Theme.of(tester.element(find.byType(PricePreviewView)))
          .extension<AppTokens>()!;
      expect(valueColor(tester, '+10%'), tokens.warningSubtleForeground);
    });
  });

  test('profile fixtures stay available to the quality tests', () {
    expect(fixtureProfile.hasAvatar, isTrue);
  });
}
