import 'package:car_rental_mobile/src/features/auth/presentation/auth_copy.dart';
import 'package:car_rental_mobile/src/shared/presentation/content_width.dart';
import 'package:flutter/material.dart';

abstract final class ShellCopy {
  static const carsTab = 'Cars';
  static const rentalsTab = 'Rentals';
  static const accountTab = 'Account';
}

enum MainTab {
  cars(ShellCopy.carsTab, Icons.directions_car_outlined, Icons.directions_car),
  rentals(
    ShellCopy.rentalsTab,
    Icons.receipt_long_outlined,
    Icons.receipt_long,
  ),
  account(ShellCopy.accountTab, Icons.person_outline, Icons.person);

  const MainTab(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class MainShell extends StatelessWidget {
  const MainShell({
    required this.currentTab,
    required this.onSelectTab,
    required this.body,
    super.key,
  });

  final MainTab currentTab;
  final ValueChanged<MainTab> onSelectTab;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(bottom: false, child: body),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentTab.index,
        onDestinationSelected: (index) => onSelectTab(MainTab.values[index]),
        destinations: [
          for (final tab in MainTab.values)
            NavigationDestination(
              icon: Icon(tab.icon),
              selectedIcon: Icon(tab.selectedIcon),
              label: tab.label,
            ),
        ],
      ),
    );
  }
}

class GuestSignInPrompt extends StatelessWidget {
  const GuestSignInPrompt({
    required this.title,
    required this.onLogin,
    required this.onCreateAccount,
    super.key,
  });

  final String title;
  final VoidCallback onLogin;
  final VoidCallback onCreateAccount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ContentWidth(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AuthCopy.loginSubtitle,
                textAlign: TextAlign.center,
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: onLogin,
                child: const Text(AuthCopy.loginButton),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onCreateAccount,
                child: const Text(AuthCopy.createAccountLink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
