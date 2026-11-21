import 'dart:async';

import 'package:car_rental_mobile/src/features/profile/application/profile_edit_cubit.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_rules.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_copy.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_edit_screen.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_validation.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_view_state.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_widgets.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/secure_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

ResultNote? profileNoteOf(ProfileNotice? notice) {
  if (notice == null) return null;
  final message = notice.message;
  return switch (notice.kind) {
    ProfileNoticeKind.saved => const ResultNote.success(
      ProfileCopy.updateSuccess,
    ),
    ProfileNoticeKind.saveFailed => ResultNote.error(
      message ?? ProfileCopy.unexpectedError,
      title: ProfileCopy.updateError,
    ),
    ProfileNoticeKind.avatarUploaded => const ResultNote.success(
      ProfileCopy.avatarUploadSuccess,
    ),
    ProfileNoticeKind.avatarRemoved => const ResultNote.success(
      ProfileCopy.avatarDeleteSuccess,
    ),
    ProfileNoticeKind.avatarInvalidType => const ResultNote.error(
      ProfileCopy.avatarInvalidType,
    ),
    ProfileNoticeKind.avatarTooLarge => const ResultNote.error(
      ProfileCopy.avatarTooLarge,
    ),
    ProfileNoticeKind.avatarUploadFailed => ResultNote.error(
      message ?? ProfileCopy.avatarStoreFallback,
      title: ProfileCopy.avatarUploadError,
    ),
    ProfileNoticeKind.avatarRemoveFailed => const ResultNote.error(
      ProfileCopy.unexpectedError,
      title: ProfileCopy.avatarDeleteError,
    ),
  };
}

ProfileEditViewState profileEditViewState(ProfileEditState state) {
  return ProfileEditViewState(
    status: switch (state.phase) {
      ProfileEditPhase.loading => ProfileLoadStatus.loading,
      ProfileEditPhase.ready => ProfileLoadStatus.ready,
      ProfileEditPhase.failure => ProfileLoadStatus.failure,
    },
    profile: state.profile,
    avatarBusy: switch (state.avatar) {
      AvatarActivity.none => AvatarBusy.none,
      AvatarActivity.uploading => AvatarBusy.uploading,
      AvatarActivity.removing => AvatarBusy.removing,
    },
    saving: state.saving,
    firstNameError:
        profileFieldIssueText(state.issues.firstName) ??
        state.serverErrors['firstName'],
    lastNameError:
        profileFieldIssueText(state.issues.lastName) ??
        state.serverErrors['lastName'],
    phoneError:
        profileFieldIssueText(state.issues.phone) ??
        state.serverErrors['phone'],
    note: profileNoteOf(state.notice),
    loadErrorMessage: state.loadMessage,
  );
}

class ProfileEditPage extends StatelessWidget {
  const ProfileEditPage({
    required this.imageBuilder,
    required this.onBack,
    super.key,
  });

  final SecureImageBuilder imageBuilder;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProfileEditCubit>();
    return BlocBuilder<ProfileEditCubit, ProfileEditState>(
      builder: (context, state) {
        return ProfileEditScreen(
          key: ValueKey(state.phase),
          state: profileEditViewState(state),
          imageBuilder: imageBuilder,
          onBack: onBack,
          onRetry: () => unawaited(cubit.load()),
          onSave: (form) => unawaited(
            cubit.save(
              ProfileUpdate(
                firstName: form.firstName,
                lastName: form.lastName,
                phone: form.phone,
              ),
            ),
          ),
          onChangePhoto: () => unawaited(cubit.changePhoto()),
          onRemovePhoto: () => unawaited(cubit.removePhoto()),
        );
      },
    );
  }
}
