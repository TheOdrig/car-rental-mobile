import 'package:car_rental_mobile/src/features/auth/application/session_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Car Rental')),
      body: Center(
        child: BlocBuilder<SessionCubit, SessionState>(
          builder: (context, state) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  state.profile?.username ?? '',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                const Text('Browse cars soon.'),
                const SizedBox(height: 24),
                OutlinedButton(
                  onPressed: context.read<SessionCubit>().logout,
                  child: const Text('Log out'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
