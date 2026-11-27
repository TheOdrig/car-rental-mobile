import 'package:car_rental_mobile/src/features/damages/domain/damage_rules.dart';
import 'package:car_rental_mobile/src/features/damages/presentation/damages_copy.dart';
import 'package:car_rental_mobile/src/shared/presentation/app_text_field.dart';
import 'package:car_rental_mobile/src/shared/presentation/content_width.dart';
import 'package:car_rental_mobile/src/shared/presentation/notice_banner.dart';
import 'package:flutter/material.dart';

enum DamageDisputePhase { idle, submitting, succeeded }

@immutable
class DamageDisputeFormData {
  const DamageDisputeFormData({this.reason = '', this.comments = ''});

  final String reason;
  final String comments;
}

@immutable
class DamageDisputeErrors {
  const DamageDisputeErrors({this.reason, this.comments});

  final String? reason;
  final String? comments;

  bool get isEmpty => reason == null && comments == null;
}

String? disputeIssueText(DisputeIssue? issue) => switch (issue) {
  DisputeIssue.reasonRequired => DamagesCopy.reasonRequired,
  DisputeIssue.reasonTooLong => DamagesCopy.reasonTooLong,
  DisputeIssue.commentsTooLong => DamagesCopy.commentsTooLong,
  null => null,
};

DamageDisputeErrors validateDispute(DamageDisputeFormData form) {
  final issues = checkDispute(reason: form.reason, comments: form.comments);
  return DamageDisputeErrors(
    reason: disputeIssueText(issues.reason),
    comments: disputeIssueText(issues.comments),
  );
}

@immutable
class DamageDisputeViewState {
  const DamageDisputeViewState({
    this.phase = DamageDisputePhase.idle,
    this.reasonError,
    this.commentsError,
    this.failureMessage,
  });

  final DamageDisputePhase phase;
  final String? reasonError;
  final String? commentsError;
  final String? failureMessage;

  bool get submitting => phase == DamageDisputePhase.submitting;
}

class DamageDisputeScreen extends StatefulWidget {
  const DamageDisputeScreen({
    required this.state,
    required this.onCancel,
    required this.onSubmit,
    required this.onDone,
    this.initialForm,
    super.key,
  });

  final DamageDisputeViewState state;
  final VoidCallback onCancel;
  final ValueChanged<DamageDisputeFormData> onSubmit;
  final VoidCallback onDone;
  final DamageDisputeFormData? initialForm;

  @override
  State<DamageDisputeScreen> createState() => _DamageDisputeScreenState();
}

class _DamageDisputeScreenState extends State<DamageDisputeScreen> {
  late final TextEditingController _reason;
  late final TextEditingController _comments;

  @override
  void initState() {
    super.initState();
    _reason = TextEditingController(text: widget.initialForm?.reason);
    _comments = TextEditingController(text: widget.initialForm?.comments);
  }

  @override
  void dispose() {
    _reason.dispose();
    _comments.dispose();
    super.dispose();
  }

  bool _submitted = false;

  DamageDisputeErrors get _errors => validateDispute(
    DamageDisputeFormData(reason: _reason.text, comments: _comments.text),
  );

  void _submit() {
    if (widget.state.submitting) return;
    setState(() => _submitted = true);
    widget.onSubmit(
      DamageDisputeFormData(reason: _reason.text, comments: _comments.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final scheme = Theme.of(context).colorScheme;
    final succeeded = state.phase == DamageDisputePhase.succeeded;
    return Scaffold(
      appBar: AppBar(
        leading: CloseButton(onPressed: widget.onCancel),
        title: const Text(DamagesCopy.disputeScreenTitle),
        backgroundColor: scheme.surface,
        scrolledUnderElevation: 0,
      ),
      body: ListView(
        padding: centeredPadding(context, top: 8, bottom: 24),
        children: [
          if (succeeded) ...[
            const NoticeBanner.success(message: DamagesCopy.disputeSubmitted),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: widget.onDone,
              child: const Text(DamagesProposedCopy.backToReport),
            ),
          ] else ...[
            if (state.failureMessage != null) ...[
              NoticeBanner.error(
                title: DamagesCopy.disputeFailed,
                message: state.failureMessage!,
              ),
              const SizedBox(height: 16),
            ],
            Text(
              DamagesCopy.disputeDescription,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: DamagesCopy.reasonLabel,
              hint: DamagesCopy.reasonPlaceholder,
              controller: _reason,
              errorText: state.reasonError,
              live: _submitted,
              liveError: (_) => _errors.reason,
              enabled: !state.submitting,
              minLines: 4,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: DamagesCopy.commentsLabel,
              hint: DamagesCopy.commentsPlaceholder,
              controller: _comments,
              errorText: state.commentsError,
              live: _submitted,
              liveError: (_) => _errors.comments,
              enabled: !state.submitting,
              minLines: 3,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: state.submitting ? null : _submit,
              child: state.submitting
                  ? const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 8),
                        Flexible(child: Text(DamagesCopy.submitting)),
                      ],
                    )
                  : const Text(DamagesCopy.submit),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: state.submitting ? null : widget.onCancel,
              child: const Text(DamagesCopy.cancel),
            ),
          ],
        ],
      ),
    );
  }
}
