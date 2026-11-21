import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/secure_image.dart';
import 'package:flutter/material.dart';

const profileAvatarUrl = '/api/v1/files/avatars/fixture-avatar.png';

const fixtureProfile = ProfileDetails(
  id: 41,
  username: 'jrivers',
  email: 'jordan.rivers@example.com',
  firstName: 'Jordan',
  lastName: 'Rivers',
  phone: '+905551234567',
  avatarUrl: profileAvatarUrl,
  emailVerified: true,
);

const fixtureProfileNoPhoto = ProfileDetails(
  id: 41,
  username: 'jrivers',
  email: 'jordan.rivers@example.com',
  firstName: 'Jordan',
  lastName: 'Rivers',
  phone: '+905551234567',
  emailVerified: true,
);

const fixtureProfileUnverified = ProfileDetails(
  id: 41,
  username: 'jrivers',
  email: 'jordan.rivers@example.com',
  firstName: 'Jordan',
  lastName: 'Rivers',
  avatarUrl: profileAvatarUrl,
  emailVerified: false,
);

const fixtureProfileSaved = ProfileDetails(
  id: 41,
  username: 'jrivers',
  email: 'jordan.rivers@example.com',
  firstName: 'Jordan',
  lastName: 'Rivers-Hale',
  phone: '+905559876543',
  avatarUrl: profileAvatarUrl,
  emailVerified: true,
);

const fixtureProfileNameless = ProfileDetails(
  id: 42,
  username: 'sam.test',
  avatarUrl: null,
);

const pendingImageMarker = 'pending';
const brokenImageMarker = 'broken';

int _checksum(String text) =>
    text.codeUnits.fold<int>(7, (sum, unit) => (sum * 31 + unit) % 360);

Widget fixtureImageBuilder(
  BuildContext context,
  String url,
  SecureImagePlaceholders placeholders,
) {
  if (url.contains(pendingImageMarker)) return placeholders.loading(context);
  if (url.contains(brokenImageMarker)) return placeholders.failed(context);
  final hue = _checksum(url).toDouble();
  final base = HSLColor.fromAHSL(1, hue, 0.4, 0.5).toColor();
  final deep = HSLColor.fromAHSL(1, hue, 0.45, 0.32).toColor();
  return DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [base, deep],
      ),
    ),
    child: Center(
      child: Icon(
        url.contains('/avatars/') ? Icons.person : Icons.photo_outlined,
        color: Colors.white70,
        size: 36,
      ),
    ),
  );
}
