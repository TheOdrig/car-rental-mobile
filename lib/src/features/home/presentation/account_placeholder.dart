import 'package:car_rental_mobile/src/features/auth/application/session_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AccountPlaceholder extends StatelessWidget {
  const AccountPlaceholder({required this.onLogout, super.key});

  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: BlocBuilder<SessionCubit, SessionState>(
        builder: (context, state) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                state.profile?.username ?? '',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 24),
              OutlinedButton(onPressed: onLogout, child: const Text('Log out')),
            ],
          );
        },
      ),
    );
  }
}
