import 'dart:async';

import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_copy.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_validation.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_view_state.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_widgets.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/secure_image.dart';
import 'package:car_rental_mobile/src/shared/presentation/app_text_field.dart';
import 'package:car_rental_mobile/src/shared/presentation/confirm_dialog.dart';
import 'package:car_rental_mobile/src/shared/presentation/content_width.dart';
import 'package:car_rental_mobile/src/shared/presentation/notice_banner.dart';
import 'package:car_rental_mobile/src/shared/presentation/scroll_to_top.dart';
import 'package:car_rental_mobile/src/shared/presentation/section_card.dart';
import 'package:car_rental_mobile/src/shared/presentation/skeleton.dart';
import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({
    required this.state,
    required this.imageBuilder,
    required this.onBack,
    required this.onRetry,
    required this.onSave,
    required this.onChangePhoto,
    required this.onRemovePhoto,
    this.initialForm,
    super.key,
  });

  final ProfileEditViewState state;
  final SecureImageBuilder imageBuilder;
  final VoidCallback onBack;
  final VoidCallback onRetry;
  final ValueChanged<ProfileFormData> onSave;
  final VoidCallback onChangePhoto;
  final VoidCallback onRemovePhoto;
  final ProfileFormData? initialForm;

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  late final TextEditingController _phone;
  final ScrollController _scroll = ScrollController();
  bool _submitted = false;
  bool _discarding = false;

  ProfileFormData get _original => widget.state.profile == null
      ? const ProfileFormData()
      : ProfileFormData.of(widget.state.profile!);

  ProfileFormData get _form => ProfileFormData(
    firstName: _firstName.text,
    lastName: _lastName.text,
    phone: _phone.text,
  );

  @override
  void initState() {
    super.initState();
    final start = widget.initialForm ?? _original;
    _firstName = TextEditingController(text: start.firstName);
    _lastName = TextEditingController(text: start.lastName);
    _phone = TextEditingController(text: start.phone);
    for (final controller in [_firstName, _lastName, _phone]) {
      controller.addListener(_changed);
    }
  }

  void _changed() => setState(() {});

  @override
  void didUpdateWidget(ProfileEditScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final note = widget.state.note;
    if (note == null) return;
    final before = oldWidget.state.note;
    final changed =
        before == null ||
        before.message != note.message ||
        before.tone != note.tone;
    final finished =
        (oldWidget.state.saving && !widget.state.saving) ||
        (oldWidget.state.avatarBusyNow && !widget.state.avatarBusyNow);
    if (changed || finished) scrollToTopAfterBuild(context, _scroll);
  }

  bool get _dirty =>
      widget.state.status == ProfileLoadStatus.ready &&
      widget.state.profile != null &&
      !_form.sameAs(_original);

  Future<void> _leave() async {
    if (!_dirty || _discarding) {
      widget.onBack();
      return;
    }
    final discard = await showConfirmDialog(
      context,
      title: ProfileCopy.discardTitle,
      message: ProfileCopy.discardMessage,
      cancelLabel: ProfileCopy.discardKeep,
      confirmLabel: ProfileCopy.discardConfirm,
    );
    if (!discard || !mounted) return;
    setState(() => _discarding = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onBack();
    });
  }

  Future<void> _confirmRemove() async {
    final remove = await showConfirmDialog(
      context,
      title: ProfileCopy.removePhotoTitle,
      message: ProfileCopy.removePhotoMessage,
      cancelLabel: ProfileCopy.removePhotoCancel,
      confirmLabel: ProfileCopy.removePhotoConfirm,
    );
    if (remove && mounted) widget.onRemovePhoto();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _firstName.dispose();
    _lastName.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return PopScope(
      canPop: !_dirty || _discarding,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave());
      },
      child: _scaffold(context, state),
    );
  }

  Widget _scaffold(BuildContext context, ProfileEditViewState state) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => unawaited(_leave())),
        title: const Text(ProfileCopy.profileTitle),
        backgroundColor: Theme.of(context).colorScheme.surface,
        scrolledUnderElevation: 0,
      ),
      body: switch (state.status) {
        ProfileLoadStatus.loading => const _Skeleton(),
        ProfileLoadStatus.failure => ListView(
          padding: centeredPadding(context, top: 16, bottom: 16),
          children: [
            NoticeBanner.error(
              title: ProfileCopy.loadErrorTitle,
              message: state.loadErrorMessage ?? ProfileCopy.loadErrorFallback,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: widget.onRetry,
              child: const Text(ProfileCopy.tryAgain),
            ),
          ],
        ),
        ProfileLoadStatus.ready => _body(context, state),
      },
    );
  }

  Widget _body(BuildContext context, ProfileEditViewState state) {
    final profile = state.profile!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    final enabled = !state.saving;
    final dirty = !_form.sameAs(_original);
    final photoBusy = state.avatarBusyNow;
    return ListView(
      controller: _scroll,
      padding: centeredPadding(context, top: 8, bottom: 24),
      children: [
        if (state.note != null) ...[
          NoticeBanner.forNote(state.note!),
          const SizedBox(height: 16),
        ],
        Container(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border.all(color: scheme.outline),
            borderRadius: BorderRadius.circular(tokens.radiusLg),
          ),
          child: Column(
            children: [
              Stack(
                children: [
                  ProfileAvatar(
                    profile: profile,
                    imageBuilder: widget.imageBuilder,
                    size: 112,
                    busy: photoBusy,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Tooltip(
                      message: ProfileCopy.changePicture,
                      child: Material(
                        color: scheme.primary,
                        shape: CircleBorder(
                          side: BorderSide(color: scheme.surface, width: 2),
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: photoBusy ? null : widget.onChangePhoto,
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Icon(
                              Icons.photo_camera_outlined,
                              size: 20,
                              color: scheme.onPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (profile.hasAvatar) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: photoBusy
                      ? null
                      : () => unawaited(_confirmRemove()),
                  style: TextButton.styleFrom(foregroundColor: scheme.error),
                  icon: state.avatarBusy == AvatarBusy.removing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.delete_outline, size: 18),
                  label: const Text(ProfileCopy.removePhoto),
                ),
              ],
              const SizedBox(height: 16),
              ProfileIdentity(profile: profile),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: ProfileCopy.personalInformation,
          children: [
            AppTextField(
              label: ProfileCopy.firstNameLabel,
              controller: _firstName,
              errorText: state.firstNameError,
              live: _submitted,
              liveError: (_) => validateProfile(_form).firstName,
              enabled: enabled,
              autofillHints: const [AutofillHints.givenName],
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: ProfileCopy.lastNameLabel,
              controller: _lastName,
              errorText: state.lastNameError,
              live: _submitted,
              liveError: (_) => validateProfile(_form).lastName,
              enabled: enabled,
              autofillHints: const [AutofillHints.familyName],
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            _EmailField(profile: profile),
            const SizedBox(height: 16),
            AppTextField(
              label: ProfileCopy.phoneLabel,
              controller: _phone,
              hint: ProfileCopy.phonePlaceholder,
              errorText: state.phoneError,
              live: _submitted,
              liveError: (_) => validateProfile(_form).phone,
              enabled: enabled,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _save(dirty),
            ),
            const SizedBox(height: 6),
            Text(
              ProfileCopy.phoneHint,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: state.saving || !dirty ? null : () => _save(dirty),
          child: state.saving
              ? const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 8),
                    Flexible(child: Text(ProfileCopy.saveChanges)),
                  ],
                )
              : const Text(ProfileCopy.saveChanges),
        ),
      ],
    );
  }

  void _save(bool dirty) {
    if (!dirty || widget.state.saving) return;
    setState(() => _submitted = true);
    widget.onSave(_form);
  }
}

class _EmailField extends StatefulWidget {
  const _EmailField({required this.profile});

  final ProfileDetails profile;

  @override
  State<_EmailField> createState() => _EmailFieldState();
}

class _EmailFieldState extends State<_EmailField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.profile.email ?? '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final verified = widget.profile.emailVerified;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: ProfileCopy.emailLabel,
          controller: _controller,
          enabled: false,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (verified == true)
              _Badge(
                icon: Icons.check_circle_outline,
                label: ProfileCopy.verified,
                background: tokens.successSubtle,
                foreground: tokens.successSubtleForeground,
              )
            else if (verified == false)
              _Badge(
                icon: Icons.cancel_outlined,
                label: ProfileCopy.notVerified,
                background: Colors.transparent,
                foreground: scheme.onSurfaceVariant,
                border: scheme.outline,
              ),
            Text(
              ProfileCopy.emailHint,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    this.border,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        border: border == null ? null : Border.all(color: border!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: foreground),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return SkeletonList(
      padding: centeredPadding(context, top: 16, bottom: 16),
      children: [
        SkeletonFrame(
          padding: const EdgeInsets.all(24),
          child: const Column(
            children: [
              SkeletonBox(width: 112, height: 112),
              SizedBox(height: 16),
              SkeletonBox(width: 128, height: 24),
              SizedBox(height: 8),
              SkeletonBox(width: 192),
              SizedBox(height: 8),
              SkeletonBox(width: 96),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SkeletonFrame(
          padding: const EdgeInsets.all(24),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SkeletonBox(width: 160, height: 24),
              SizedBox(height: 16),
              SkeletonBox(height: 40),
              SizedBox(height: 16),
              SkeletonBox(height: 40),
              SizedBox(height: 16),
              SkeletonBox(height: 40),
            ],
          ),
        ),
      ],
    );
  }
}
