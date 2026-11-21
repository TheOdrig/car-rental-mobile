import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_widgets.dart';
import 'package:flutter/foundation.dart';

enum ProfileLoadStatus { loading, ready, failure }

enum AvatarBusy { none, uploading, removing }

@immutable
class ProfileEditViewState {
  const ProfileEditViewState({
    this.status = ProfileLoadStatus.ready,
    this.profile,
    this.avatarBusy = AvatarBusy.none,
    this.saving = false,
    this.firstNameError,
    this.lastNameError,
    this.phoneError,
    this.note,
    this.loadErrorMessage,
  });

  final ProfileLoadStatus status;
  final ProfileDetails? profile;
  final AvatarBusy avatarBusy;
  final bool saving;
  final String? firstNameError;
  final String? lastNameError;
  final String? phoneError;
  final ResultNote? note;
  final String? loadErrorMessage;

  bool get avatarBusyNow => avatarBusy != AvatarBusy.none;
}

@immutable
class ChangePasswordViewState {
  const ChangePasswordViewState({
    this.submitting = false,
    this.currentError,
    this.newError,
    this.confirmError,
    this.note,
  });

  final bool submitting;
  final String? currentError;
  final String? newError;
  final String? confirmError;
  final ResultNote? note;
}
