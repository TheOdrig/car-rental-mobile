import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_copy.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_widgets.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/secure_image.dart';
import 'package:car_rental_mobile/src/shared/presentation/content_width.dart';
import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({
    required this.profile,
    required this.imageBuilder,
    required this.onOpenProfile,
    required this.onOpenSecurity,
    required this.onOpenDamages,
    required this.onLogout,
    super.key,
  });

  final ProfileDetails profile;
  final SecureImageBuilder imageBuilder;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenSecurity;
  final VoidCallback onOpenDamages;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    return ListView(
      padding: centeredPadding(context, top: 16, bottom: 24),
      children: [
        Semantics(
          header: true,
          child: Text(
            ProfileCopy.accountTitle,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border.all(color: scheme.outline),
            borderRadius: BorderRadius.circular(tokens.radiusLg),
          ),
          child: Row(
            children: [
              ProfileAvatar(
                profile: profile,
                imageBuilder: imageBuilder,
                size: 64,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ProfileIdentity(
                  profile: profile,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  textAlign: TextAlign.start,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Material(
          color: scheme.surface,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: scheme.outline),
            borderRadius: BorderRadius.circular(tokens.radiusLg),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _EntryTile(
                icon: Icons.person_outline,
                label: ProfileCopy.personalInfo,
                onTap: onOpenProfile,
              ),
              Divider(height: 1, color: scheme.outline),
              _EntryTile(
                icon: Icons.shield_outlined,
                label: ProfileCopy.security,
                onTap: onOpenSecurity,
              ),
              Divider(height: 1, color: scheme.outline),
              _EntryTile(
                icon: Icons.warning_amber_rounded,
                label: ProfileCopy.myDamages,
                onTap: onOpenDamages,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton(
          onPressed: onLogout,
          child: const Text(ProfileCopy.logOut),
        ),
      ],
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(icon, color: scheme.onSurfaceVariant),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
      trailing: Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
      onTap: onTap,
    );
  }
}
