import 'dart:async';

import 'package:car_rental_mobile/src/features/profile/application/profile_changes.dart';
import 'package:car_rental_mobile/src/features/profile/domain/avatar_picker.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_failure.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_repository.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_rules.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum ProfileEditPhase { loading, ready, failure }

enum AvatarActivity { none, uploading, removing }

enum ProfileNoticeKind {
  saved,
  saveFailed,
  avatarUploaded,
  avatarRemoved,
  avatarInvalidType,
  avatarTooLarge,
  avatarUploadFailed,
  avatarRemoveFailed,
}

@immutable
class ProfileNotice {
  const ProfileNotice(this.kind, {this.message});

  final ProfileNoticeKind kind;
  final String? message;
}

@immutable
class ProfileEditState {
  const ProfileEditState({
    this.phase = ProfileEditPhase.loading,
    this.profile,
    this.avatar = AvatarActivity.none,
    this.saving = false,
    this.issues = const ProfileIssues(),
    this.serverErrors = const {},
    this.notice,
    this.loadMessage,
  });

  final ProfileEditPhase phase;
  final ProfileDetails? profile;
  final AvatarActivity avatar;
  final bool saving;
  final ProfileIssues issues;
  final Map<String, String> serverErrors;
  final ProfileNotice? notice;
  final String? loadMessage;

  bool get busy => saving || avatar != AvatarActivity.none;

  ProfileEditState copyWith({
    ProfileEditPhase? phase,
    ProfileDetails? profile,
    AvatarActivity? avatar,
    bool? saving,
    ProfileIssues? issues,
    Map<String, String>? serverErrors,
    ProfileNotice? notice,
    bool clearNotice = false,
    String? loadMessage,
    bool clearLoadMessage = false,
  }) {
    return ProfileEditState(
      phase: phase ?? this.phase,
      profile: profile ?? this.profile,
      avatar: avatar ?? this.avatar,
      saving: saving ?? this.saving,
      issues: issues ?? this.issues,
      serverErrors: serverErrors ?? this.serverErrors,
      notice: clearNotice ? null : notice ?? this.notice,
      loadMessage: clearLoadMessage ? null : loadMessage ?? this.loadMessage,
    );
  }
}

class ProfileEditCubit extends Cubit<ProfileEditState> {
  ProfileEditCubit({
    required this._repository,
    required this._picker,
    required this._changes,
  }) : super(const ProfileEditState());

  final ProfileRepository _repository;
  final AvatarPicker _picker;
  final ProfileChanges _changes;

  Future<void> load() async {
    emit(const ProfileEditState());
    try {
      final profile = await _repository.profile();
      if (isClosed) return;
      emit(ProfileEditState(phase: ProfileEditPhase.ready, profile: profile));
      _changes.notify(profile);
    } on ProfileFailure catch (failure) {
      if (isClosed) return;
      emit(
        ProfileEditState(
          phase: ProfileEditPhase.failure,
          loadMessage: failure is ProfileUnknownFailure
              ? failure.message
              : null,
        ),
      );
    } on Object {
      if (isClosed) return;
      emit(const ProfileEditState(phase: ProfileEditPhase.failure));
    }
  }

  Future<void> save(ProfileUpdate update) async {
    if (state.profile == null || state.busy) return;
    final issues = checkProfile(update);
    if (!issues.isEmpty) {
      emit(
        state.copyWith(
          issues: issues,
          serverErrors: const {},
          clearNotice: true,
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        saving: true,
        issues: const ProfileIssues(),
        serverErrors: const {},
        clearNotice: true,
      ),
    );
    try {
      final profile = await _repository.updateProfile(update);
      if (isClosed) return;
      emit(
        state.copyWith(
          saving: false,
          profile: profile,
          notice: const ProfileNotice(ProfileNoticeKind.saved),
        ),
      );
      _changes.notify(profile);
    } on ProfileValidationFailure catch (failure) {
      if (isClosed) return;
      emit(
        state.copyWith(
          saving: false,
          serverErrors: failure.fieldErrors,
          notice: ProfileNotice(
            ProfileNoticeKind.saveFailed,
            message: failure.message,
          ),
        ),
      );
    } on Object {
      if (isClosed) return;
      emit(
        state.copyWith(
          saving: false,
          notice: const ProfileNotice(ProfileNoticeKind.saveFailed),
        ),
      );
    }
  }

  Future<void> changePhoto() async {
    final current = state.profile;
    if (current == null || state.busy) return;
    final PickedAvatar? picked;
    try {
      picked = await _picker.pick();
    } on Object {
      if (isClosed) return;
      emit(
        state.copyWith(
          notice: const ProfileNotice(ProfileNoticeKind.avatarUploadFailed),
        ),
      );
      return;
    }
    if (picked == null || isClosed) return;
    final problem = checkAvatarFile(
      mimeType: picked.mimeType,
      sizeBytes: picked.sizeBytes,
    );
    if (problem != null) {
      emit(
        state.copyWith(
          notice: ProfileNotice(switch (problem) {
            AvatarProblem.invalidType => ProfileNoticeKind.avatarInvalidType,
            AvatarProblem.tooLarge => ProfileNoticeKind.avatarTooLarge,
          }),
        ),
      );
      return;
    }
    emit(state.copyWith(avatar: AvatarActivity.uploading, clearNotice: true));
    try {
      final bytes = await picked.read();
      final url = await _repository.uploadAvatar(
        AvatarFile(name: picked.name, mimeType: picked.mimeType, bytes: bytes),
      );
      if (isClosed) return;
      final patched = (state.profile ?? current).withAvatar(
        url ?? current.avatarUrl,
      );
      emit(
        state.copyWith(
          avatar: AvatarActivity.none,
          profile: patched,
          notice: const ProfileNotice(ProfileNoticeKind.avatarUploaded),
        ),
      );
      _changes.notify(patched);
      await _reread();
    } on AvatarRejectedFailure catch (failure) {
      _avatarFailed(
        ProfileNotice(
          ProfileNoticeKind.avatarUploadFailed,
          message: failure.message,
        ),
      );
    } on Object {
      _avatarFailed(const ProfileNotice(ProfileNoticeKind.avatarUploadFailed));
    }
  }

  Future<void> removePhoto() async {
    final current = state.profile;
    if (current == null || state.busy || !current.hasAvatar) return;
    emit(state.copyWith(avatar: AvatarActivity.removing, clearNotice: true));
    try {
      await _repository.removeAvatar();
      if (isClosed) return;
      final patched = (state.profile ?? current).withAvatar(null);
      emit(
        state.copyWith(
          avatar: AvatarActivity.none,
          profile: patched,
          notice: const ProfileNotice(ProfileNoticeKind.avatarRemoved),
        ),
      );
      _changes.notify(patched);
      await _reread();
    } on Object {
      _avatarFailed(const ProfileNotice(ProfileNoticeKind.avatarRemoveFailed));
    }
  }

  void _avatarFailed(ProfileNotice notice) {
    if (isClosed) return;
    emit(state.copyWith(avatar: AvatarActivity.none, notice: notice));
  }

  Future<void> _reread() async {
    try {
      final fresh = await _repository.profile();
      if (isClosed || state.busy) return;
      emit(state.copyWith(profile: fresh));
      _changes.notify(fresh);
    } on Object {
      return;
    }
  }
}
