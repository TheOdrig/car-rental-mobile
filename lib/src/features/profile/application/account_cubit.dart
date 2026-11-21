import 'dart:async';

import 'package:car_rental_mobile/src/features/profile/application/profile_changes.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AccountCubit extends Cubit<ProfileDetails> {
  AccountCubit({
    required ProfileDetails initial,
    required this._repository,
    required ProfileChanges changes,
  }) : super(initial) {
    _subscription = changes.stream.listen((profile) {
      _token++;
      if (!isClosed) emit(profile);
    });
  }

  final ProfileRepository _repository;
  late final StreamSubscription<ProfileDetails> _subscription;
  int _token = 0;

  Future<void> refresh() async {
    final token = ++_token;
    try {
      final profile = await _repository.profile();
      if (isClosed || token != _token) return;
      emit(profile);
    } on Object {
      return;
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
