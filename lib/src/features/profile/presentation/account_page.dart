import 'dart:async';

import 'package:car_rental_mobile/src/features/profile/application/account_cubit.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/account_screen.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/secure_image.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/refresh_on_resume.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({
    required this.imageBuilder,
    required this.onOpenProfile,
    required this.onOpenSecurity,
    required this.onOpenDamages,
    required this.onLogout,
    super.key,
  });

  final SecureImageBuilder imageBuilder;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenSecurity;
  final VoidCallback onOpenDamages;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AccountCubit>();
    return RefreshOnResume(
      onResume: () => unawaited(cubit.refresh()),
      child: BlocBuilder<AccountCubit, ProfileDetails>(
        builder: (context, profile) {
          return AccountScreen(
            profile: profile,
            imageBuilder: imageBuilder,
            onOpenProfile: onOpenProfile,
            onOpenSecurity: onOpenSecurity,
            onOpenDamages: onOpenDamages,
            onLogout: onLogout,
          );
        },
      ),
    );
  }
}
