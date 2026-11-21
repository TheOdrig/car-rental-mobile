import 'package:car_rental_mobile/src/dev_gallery/damage_fixture_data.dart';
import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_list_screen.dart';
import 'package:flutter/widgets.dart';

void _noop() {}

void _noopId(int id) {}

void _noopDamage(DamageReport damage) {}

Widget damageListBody(DamageListViewState state) {
  return DamageListScreen(
    state: state,
    onBack: _noop,
    onRetry: _noop,
    onOpenDamage: _noopId,
    onDispute: _noopDamage,
  );
}

GalleryState _state(
  String id,
  String label,
  String api,
  DamageListViewState state,
) {
  return GalleryState(
    id: id,
    label: label,
    api: api,
    builder: (_) => damageListBody(state),
  );
}

final damageListScreen = GalleryScreen(
  id: 'damage-list',
  title: 'My damages',
  slice: 'S6',
  decisionRefs: const ['F-09', 'DMG-01', 'DMG-02', 'D-10'],
  states: [
    _state(
      'default',
      'Default, mixed statuses',
      'GET /api/v1/damages/me returned PageResponseDamageReportDto; one '
          'fixture per status (Charged, Reported, Under Assessment, Assessed, '
          'Disputed, Resolved). Only Charged cards offer Dispute Charge '
          '(DamageStatus.canBeDisputed). Paging is open decision O-19',
      DamageListViewState(damages: damageListFixture),
    ),
    _state(
      'loading',
      'Loading',
      'GET /api/v1/damages/me in flight; three skeleton cards as on the web',
      const DamageListViewState(status: DamageListStatus.loading),
    ),
    _state(
      'empty',
      'Empty',
      'GET /api/v1/damages/me returned content [] and totalElements 0',
      const DamageListViewState(),
    ),
    _state(
      'error',
      'Error',
      'GET /api/v1/damages/me failed (network, timeout or 5xx '
          'application/problem+json)',
      const DamageListViewState(status: DamageListStatus.failure),
    ),
  ],
  groups: const [
    ElementGroup(
      name:
          'Heading "Damage Reports" and "View damage reports associated with '
          'your rentals"',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/app/(protected)/damages/my-damages-content.tsx',
    ),
    ElementGroup(
      name:
          'Card: vehicle label "Brand Model (plate)", status badge, '
          'description (two lines), severity badge, reported date, "Your '
          'Liability" when above zero, "Dispute Charge" on Charged',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/manage-damages/ui/damage-card.tsx; '
          'src/entities/damage (status and severity labels, tones, '
          'canDisputeDamage); API DamageReportDto',
    ),
    ElementGroup(
      name:
          'Empty "No damage reports found" and "Any damages associated with '
          'your rentals will appear here"; error "Failed to load damages" and '
          '"Please try again later or contact support if the problem '
          'persists."',
      provenance: Provenance.verified,
      source: 'car-rental-web damage-list.tsx and my-damages-content.tsx',
    ),
    ElementGroup(
      name: 'Try again button on the error state',
      provenance: Provenance.proposed,
      source:
          'The web error box has no retry; a phone needs one. Label reused '
          'from the rentals screens',
    ),
    ElementGroup(
      name: 'Layout: stacked cards, whole card opens the report',
      provenance: Provenance.proposed,
      source: 'Presentation detail not fixed by a decision',
    ),
  ],
  notRendered: const [
    'Numbered pagination: the web pages by 10; how mobile loads more is '
        'open decision O-19, so the preview shows one list without a footer',
  ],
);
