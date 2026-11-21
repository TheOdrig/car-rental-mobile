import 'dart:async';

import 'package:car_rental_mobile/src/features/auth/domain/auth_repository.dart';
import 'package:car_rental_mobile/src/features/auth/domain/user_profile.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum SessionStatus { unknown, restoring, signedIn, signedOut }

final class SessionState {
  const SessionState._(this.status, this.profile);

  const SessionState.unknown() : this._(SessionStatus.unknown, null);

  const SessionState.restoring() : this._(SessionStatus.restoring, null);

  const SessionState.signedIn(UserProfile profile)
    : this._(SessionStatus.signedIn, profile);

  const SessionState.signedOut() : this._(SessionStatus.signedOut, null);

  final SessionStatus status;
  final UserProfile? profile;

  @override
  bool operator ==(Object other) =>
      other is SessionState &&
      other.status == status &&
      other.profile == profile;

  @override
  int get hashCode => Object.hash(status, profile);
}

class SessionCubit extends Cubit<SessionState> {
  SessionCubit({required this._repository, required Stream<void> signedOut})
    : super(const SessionState.unknown()) {
    _signedOutSubscription = signedOut.listen((_) => _handleForcedSignOut());
  }

  final AuthRepository _repository;
  late final StreamSubscription<void> _signedOutSubscription;

  Future<void> restore() async {
    emit(const SessionState.restoring());
    try {
      final profile = await _repository.restore();
      if (isClosed) return;
      emit(
        profile == null
            ? const SessionState.signedOut()
            : SessionState.signedIn(profile),
      );
    } on Object {
      if (!isClosed) emit(const SessionState.signedOut());
    }
  }

  void signIn(UserProfile profile) => emit(SessionState.signedIn(profile));

  Future<void> logout() async {
    await _repository.logout();
    if (!isClosed) emit(const SessionState.signedOut());
  }

  void _handleForcedSignOut() {
    if (state.status == SessionStatus.signedIn ||
        state.status == SessionStatus.restoring) {
      emit(const SessionState.signedOut());
    }
  }

  @override
  Future<void> close() async {
    await _signedOutSubscription.cancel();
    return super.close();
  }
}
