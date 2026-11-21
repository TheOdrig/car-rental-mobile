import 'package:flutter/material.dart';

class RentalsPlaceholder extends StatelessWidget {
  const RentalsPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Rentals', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text('Coming soon.'),
        ],
      ),
    );
  }
}

class RentalRequestPlaceholderPage extends StatelessWidget {
  const RentalRequestPlaceholderPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Request Rental')),
      body: const Center(child: Text('Coming soon.')),
    );
  }
}
