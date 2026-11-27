import 'package:car_rental_mobile/src/features/profile/presentation/profile_copy.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_validation.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_view_state.dart';
import 'package:car_rental_mobile/src/shared/presentation/app_text_field.dart';
import 'package:car_rental_mobile/src/shared/presentation/content_width.dart';
import 'package:car_rental_mobile/src/shared/presentation/notice_banner.dart';
import 'package:car_rental_mobile/src/shared/presentation/scroll_to_top.dart';
import 'package:car_rental_mobile/src/shared/presentation/section_card.dart';
import 'package:flutter/material.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({
    required this.state,
    required this.onBack,
    required this.onSubmit,
    this.initialForm,
    super.key,
  });

  final ChangePasswordViewState state;
  final VoidCallback onBack;
  final ValueChanged<PasswordFormData> onSubmit;
  final PasswordFormData? initialForm;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  late final TextEditingController _current;
  late final TextEditingController _next;
  late final TextEditingController _confirm;
  final ScrollController _scroll = ScrollController();
  bool _submitted = false;
  bool _showCurrent = false;
  bool _showNext = false;
  bool _showConfirm = false;

  bool get _dirty =>
      _current.text.isNotEmpty ||
      _next.text.isNotEmpty ||
      _confirm.text.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final start = widget.initialForm;
    _current = TextEditingController(text: start?.current);
    _next = TextEditingController(text: start?.next);
    _confirm = TextEditingController(text: start?.confirm);
    for (final controller in [_current, _next, _confirm]) {
      controller.addListener(_changed);
    }
  }

  void _changed() => setState(() {});

  @override
  void didUpdateWidget(ChangePasswordScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final note = widget.state.note;
    if (note == null) return;
    final before = oldWidget.state.note;
    if (before == null ||
        before.message != note.message ||
        before.tone != note.tone ||
        (oldWidget.state.submitting && !widget.state.submitting)) {
      scrollToTopAfterBuild(context, _scroll);
    }
  }

  PasswordFormErrors get _errors => validatePasswordChange(
    PasswordFormData(
      current: _current.text,
      next: _next.text,
      confirm: _confirm.text,
    ),
  );

  @override
  void dispose() {
    _scroll.dispose();
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.state.submitting || !_dirty) return;
    setState(() => _submitted = true);
    widget.onSubmit(
      PasswordFormData(
        current: _current.text,
        next: _next.text,
        confirm: _confirm.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final scheme = Theme.of(context).colorScheme;
    final enabled = !state.submitting;
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: widget.onBack),
        title: const Text(ProfileCopy.security),
        backgroundColor: scheme.surface,
        scrolledUnderElevation: 0,
      ),
      body: ListView(
        controller: _scroll,
        padding: centeredPadding(context, top: 8, bottom: 24),
        children: [
          if (state.note != null) ...[
            NoticeBanner.forNote(state.note!),
            const SizedBox(height: 16),
          ],
          SectionCard(
            title: ProfileCopy.passwordTitle,
            icon: Icons.shield_outlined,
            children: [
              Text(
                ProfileCopy.passwordDescription,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: ProfileCopy.currentPasswordLabel,
                controller: _current,
                errorText: state.currentError,
                live: _submitted,
                liveError: (_) => _errors.current,
                enabled: enabled,
                obscure: !_showCurrent,
                onToggleObscure: () =>
                    setState(() => _showCurrent = !_showCurrent),
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: ProfileCopy.newPasswordLabel,
                controller: _next,
                errorText: state.newError,
                live: _submitted,
                liveError: (_) => _errors.next,
                enabled: enabled,
                obscure: !_showNext,
                onToggleObscure: () => setState(() => _showNext = !_showNext),
                autofillHints: const [AutofillHints.newPassword],
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 6),
              Text(
                ProfileCopy.passwordHint,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: ProfileCopy.confirmPasswordLabel,
                controller: _confirm,
                errorText: state.confirmError,
                live: _submitted,
                liveError: (_) => _errors.confirm,
                enabled: enabled,
                obscure: !_showConfirm,
                onToggleObscure: () =>
                    setState(() => _showConfirm = !_showConfirm),
                autofillHints: const [AutofillHints.newPassword],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: state.submitting || !_dirty ? null : _submit,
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
                          Flexible(child: Text(ProfileCopy.updatePassword)),
                        ],
                      )
                    : const Text(ProfileCopy.updatePassword),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
