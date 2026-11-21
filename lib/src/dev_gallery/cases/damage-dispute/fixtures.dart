import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damage_dispute_screen.dart';
import 'package:flutter/widgets.dart';

void _noop() {}

void _noopForm(DamageDisputeFormData form) {}

Widget damageDisputeBody(
  DamageDisputeViewState state, {
  DamageDisputeFormData? form,
}) {
  return DamageDisputeScreen(
    state: state,
    onCancel: _noop,
    onSubmit: _noopForm,
    onDone: _noop,
    initialForm: form,
  );
}

const _filled = DamageDisputeFormData(
  reason: 'The tire was already worn when I picked the car up.',
  comments: 'The pickup photos show the same sidewall.',
);

final _invalid = DamageDisputeFormData(
  reason: '   ',
  comments: 'Long note. ' * 100,
);

GalleryState _state(
  String id,
  String label,
  String api,
  DamageDisputeViewState state, {
  DamageDisputeFormData? form,
}) {
  return GalleryState(
    id: id,
    label: label,
    api: api,
    builder: (_) => damageDisputeBody(state, form: form),
  );
}

final damageDisputeScreen = GalleryScreen(
  id: 'damage-dispute',
  title: 'Dispute damage charge',
  slice: 'S6',
  decisionRefs: const ['F-09', 'DMG-02', 'D-10'],
  states: [
    _state(
      'default',
      'Default',
      'Opened from a CHARGED damage report (card button or report button). '
          'Fields map to DamageDisputeRequest: reason (required, up to 500) '
          'and comments (optional, up to 1000)',
      const DamageDisputeViewState(),
    ),
    _state(
      'filled',
      'Filled in',
      'Ready to send: POST /api/v1/damages/2204/dispute',
      const DamageDisputeViewState(),
      form: _filled,
    ),
    _state(
      'validation',
      'Validation errors',
      'Blocked on the device before sending: the reason is empty or only '
          'spaces (the API has @NotBlank), the comments are over 1000 '
          'characters',
      DamageDisputeViewState(
        reasonError: validateDispute(_invalid).reason,
        commentsError: validateDispute(_invalid).comments,
      ),
      form: _invalid,
    ),
    _state(
      'submitting',
      'Submitting',
      'POST /api/v1/damages/2204/dispute in flight; fields and buttons '
          'disabled',
      const DamageDisputeViewState(phase: DamageDisputePhase.submitting),
      form: _filled,
    ),
    _state(
      'conflict',
      'Refused: status changed',
      'POST answered 400 DAMAGE_DISPUTE_ERROR "Cannot create dispute in '
          'current status: DISPUTED" (the status is no longer CHARGED). The '
          'wording and what the app does next are open decision O-20',
      const DamageDisputeViewState(
        failureMessage: 'Cannot create dispute in current status: DISPUTED',
      ),
      form: _filled,
    ),
    _state(
      'failed',
      'Failed',
      'POST answered 5xx or no response; the form keeps what was typed',
      const DamageDisputeViewState(
        failureMessage: 'An unexpected error occurred',
      ),
      form: _filled,
    ),
    _state(
      'success',
      'Submitted',
      'POST answered 201 DamageDisputeResponse (status DISPUTED, '
          'disputeReason, disputedAt); the report is read again and shows '
          'the dispute card',
      const DamageDisputeViewState(phase: DamageDisputePhase.succeeded),
    ),
  ],
  groups: const [
    ElementGroup(
      name:
          'Title "Dispute Damage Charge" and the description with the '
          '"3-5 business days" response time, labels "Reason for Dispute *" '
          'and "Additional Comments (Optional)", placeholders, Cancel, '
          '"Submit Dispute", "Submitting..."',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/manage-damages/ui/'
          'damage-dispute-form.tsx',
    ),
    ElementGroup(
      name:
          'Validation "Reason is required", "Reason cannot exceed 500 '
          'characters", "Comments cannot exceed 1000 characters"',
      provenance: Provenance.verified,
      source:
          'car-rental-web damage-dispute-form.tsx (disputeSchema); API '
          'DamageDisputeRequest',
    ),
    ElementGroup(
      name:
          '"Dispute submitted successfully" and "Failed to submit dispute" '
          'with the API message',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/manage-damages/api/'
          'damage-mutations.ts (useDisputeDamage)',
    ),
    ElementGroup(
      name:
          'A full screen with a close button instead of the web dialog, and '
          'the button "Back to damage report" on the success state',
      provenance: Provenance.proposed,
      source:
          'The web closes the dialog and refetches; a phone needs a '
          'way back. Button copy is listed under proposed microcopy',
    ),
  ],
  notRendered: const [
    'The 3-5 business days promise is the web copy; the API has no response '
        'time, so it is a business statement to confirm, not an API fact',
    '413 PAYLOAD_TOO_LARGE: the field limits stay far below the body limit',
    '404: the API answers it for a report that is not yours, which the '
        'detail screen already covers (Not found)',
  ],
);
