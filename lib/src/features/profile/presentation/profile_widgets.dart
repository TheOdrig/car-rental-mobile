import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_copy.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/profile_validation.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/secure_image.dart';
import 'package:flutter/material.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    required this.profile,
    required this.imageBuilder,
    this.size = 96,
    this.busy = false,
    super.key,
  });

  final ProfileDetails profile;
  final SecureImageBuilder imageBuilder;
  final double size;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final Widget content = profile.hasAvatar
        ? Semantics(
            image: true,
            label: ProfileCopy.profilePicture,
            child: ExcludeSemantics(
              child: imageBuilder(
                context,
                profile.avatarUrl!,
                const SecureImagePlaceholders(),
              ),
            ),
          )
        : ColoredBox(
            color: scheme.surfaceContainerHighest,
            child: Center(
              child: Text(
                profileInitials(profile),
                style: TextStyle(
                  fontSize: size * 0.34,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          );
    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: Stack(
          fit: StackFit.expand,
          children: [
            content,
            if (busy)
              const ColoredBox(
                color: Color(0x80000000),
                child: Center(
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ProfileIdentity extends StatelessWidget {
  const ProfileIdentity({
    required this.profile,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.textAlign = TextAlign.center,
    super.key,
  });

  final ProfileDetails profile;
  final CrossAxisAlignment crossAxisAlignment;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Text(
          profileDisplayName(profile),
          textAlign: textAlign,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          profileEmailLine(profile),
          textAlign: textAlign,
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: 4),
        Text(
          ProfileCopy.handle(profile.username),
          textAlign: textAlign,
          style: TextStyle(color: muted, fontSize: 14),
        ),
      ],
    );
  }
}
