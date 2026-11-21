import 'package:car_rental_mobile/src/dev_gallery/damage_fixture_data.dart';
import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:car_rental_mobile/src/dev_gallery/profile_fixture_data.dart';
import 'package:car_rental_mobile/src/features/damages/domain/damage_report.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_detail_screen.dart';
import 'package:flutter/widgets.dart';

void _noop() {}

void _noopId(int id) {}

Widget damageDetailBody(DamageDetailViewState state) {
  return DamageDetailScreen(
    state: state,
    imageBuilder: fixtureImageBuilder,
    onBack: _noop,
    onRetry: _noop,
    onDispute: _noop,
    onOpenRental: _noopId,
  );
}

DamageDetailViewState _ready(DamageReport damage) =>
    DamageDetailViewState(damage: damage);

GalleryState _state(
  String id,
  String label,
  String api,
  DamageDetailViewState state,
) {
  return GalleryState(
    id: id,
    label: label,
    api: api,
    builder: (_) => damageDetailBody(state),
  );
}

final damageDetailScreen = GalleryScreen(
  id: 'damage-detail',
  title: 'Damage report',
  slice: 'S6',
  decisionRefs: const ['F-09', 'DMG-01', 'DMG-02', 'DMG-03', 'D-11'],
  states: [
    _state(
      'default',
      'Charged, can dispute',
      'GET /api/v1/damages/2201 returned DamageReportDto (status CHARGED, '
          'repairCostEstimate, customerLiability, three photos). Dispute '
          'Charge is offered only while the status is CHARGED. Photo URLs '
          'need bearer headers (DMG-03 stays open): the gallery draws local '
          'placeholders',
      _ready(damageCharged),
    ),
    _state(
      'reported',
      'Reported, no assessment yet',
      'DamageReportDto with status REPORTED: no severity ("Not assessed"), '
          'no location ("Not specified"), no cost, no photos. No dispute',
      _ready(damageReported),
    ),
    _state(
      'assessed',
      'Assessed, not chargeable yet',
      'DamageReportDto with status ASSESSED: cost details shown, no dispute '
          'button (only CHARGED can be disputed)',
      _ready(damageAssessed),
    ),
    _state(
      'disputed',
      'Dispute under review',
      'DamageReportDto with status DISPUTED: disputeReason, disputeComments, '
          'disputedAt and originalLiability under "Your dispute"',
      _ready(damageDisputed),
    ),
    _state(
      'resolved',
      'Dispute resolved, refund',
      'DamageReportDto with status RESOLVED: customerLiability is the final '
          'liability, refundAmount, resolutionNotes and resolvedAt under '
          '"How your dispute ended"',
      _ready(damageResolved),
    ),
    _state(
      'photos-loading',
      'Photos loading',
      'The photo requests are still in flight: loading tiles',
      _ready(damageWithPhotos(pendingImageMarker)),
    ),
    _state(
      'photo-failed',
      'Photo failed to load',
      'A photo request failed (404, 401 or network): that tile shows the '
          'broken-image placeholder and keeps its file name as the label; '
          'the rest still load. The web shows the same placeholder',
      _ready(damageWithPhotos(brokenImageMarker)),
    ),
    _state(
      'loading',
      'Loading',
      'GET /api/v1/damages/2201 in flight; skeleton',
      const DamageDetailViewState(status: DamageDetailStatus.loading),
    ),
    _state(
      'not-found',
      'Not found',
      'GET /api/v1/damages/{id} answered 404: the report does not exist or '
          'belongs to another account (the API gives the same answer for '
          'both)',
      const DamageDetailViewState(status: DamageDetailStatus.notFound),
    ),
    _state(
      'error',
      'Error',
      'GET /api/v1/damages/{id} failed (network, timeout or 5xx)',
      const DamageDetailViewState(status: DamageDetailStatus.failure),
    ),
  ],
  groups: const [
    ElementGroup(
      name:
          'Heading "Damage Report", "Reported on {date}", "Dispute Charge", '
          'cards Damage Information, Rental Details, Cost Details, Photos '
          'with their field labels and "Not specified"',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/app/(protected)/damages/[id]/'
          'my-damage-detail-content.tsx',
    ),
    ElementGroup(
      name:
          'Dispute card: "Your dispute" or "How your dispute ended", Disputed '
          'on, Original liability, Final liability, Refunded to you, Resolved '
          'on, Your reason, Your comments, Notes from our team',
      provenance: Provenance.verified,
      source:
          'car-rental-web my-damage-detail-content.tsx (dispute-outcome); '
          'API DamageReportDto dispute fields',
    ),
    ElementGroup(
      name:
          'Status and severity labels and tones, category labels, vehicle '
          'label, rental reference CR-000000 as a link to the rental',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/entities/damage/model/status-presentation.ts, '
          'lib/utils.ts; src/entities/car/ui/vehicle-label.tsx',
    ),
    ElementGroup(
      name:
          'Not found "Damage report not found" and its message with Go '
          'Back; error "Failed to load the damage report" and "Please check '
          'your connection and try again."',
      provenance: Provenance.verified,
      source: 'car-rental-web my-damage-detail-content.tsx',
    ),
    ElementGroup(
      name: 'Try again button on the error state',
      provenance: Provenance.proposed,
      source:
          'The web ErrorMessage has a retry link; the label is reused from '
          'the rentals screens',
    ),
    ElementGroup(
      name:
          'Photo grid: two columns of square tiles, no tap action; fields '
          'stacked in one column',
      provenance: Provenance.proposed,
      source:
          'The web shows a 2 to 4 column grid without a viewer; a tap to '
          'enlarge is open decision O-18',
    ),
  ],
  notRendered: const [
    'Tap to enlarge a photo: open decision O-18',
    'Photo file size and upload time: DamagePhotoDto has them; the web '
        'does not show them, so they are not rendered',
    'Insurance deductible and assessment notes: DamageReportDto has them; '
        'the web customer page does not show them, so they are not rendered',
  ],
);
