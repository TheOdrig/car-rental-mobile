import 'dart:async';

import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';

class ProfileChanges {
  final StreamController<ProfileDetails> _controller =
      StreamController<ProfileDetails>.broadcast();

  Stream<ProfileDetails> get stream => _controller.stream;

  void notify(ProfileDetails profile) {
    if (!_controller.isClosed) _controller.add(profile);
  }

  Future<void> dispose() => _controller.close();
}
