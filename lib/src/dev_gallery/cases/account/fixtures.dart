import 'package:car_rental_mobile/src/app/main_shell.dart';
import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:car_rental_mobile/src/dev_gallery/profile_fixture_data.dart';
import 'package:car_rental_mobile/src/features/profile/domain/profile_details.dart';
import 'package:car_rental_mobile/src/features/profile/presentation/account_screen.dart';
import 'package:flutter/widgets.dart';

void _noop() {}

void _noopTab(MainTab tab) {}

Widget accountBody(ProfileDetails profile) {
  return AccountScreen(
    profile: profile,
    imageBuilder: fixtureImageBuilder,
    onOpenProfile: _noop,
    onOpenSecurity: _noop,
    onOpenDamages: _noop,
    onLogout: _noop,
  );
}

Widget accountShell(ProfileDetails profile) {
  return MainShell(
    currentTab: MainTab.account,
    onSelectTab: _noopTab,
    body: accountBody(profile),
  );
}

final accountScreen = GalleryScreen(
  id: 'account',
  title: 'Account (signed in)',
  slice: 'S6',
  decisionRefs: const ['F-08', 'F-09', 'PRF-01', 'DMG-01', 'D-10', 'D-21'],
  states: [
    GalleryState(
      id: 'default',
      label: 'Signed in, photo',
      api:
          'GET /api/v1/users/me/profile returned UserDto (id, username, '
          'email, firstName, lastName, avatarUrl). The guest prompt for the '
          'same tab is the car-list state Account tab, guest (D-10)',
      builder: (_) => accountShell(fixtureProfile),
    ),
    GalleryState(
      id: 'no-photo',
      label: 'No photo',
      api:
          'UserDto without avatarUrl: initials of first and last name are '
          'shown instead',
      builder: (_) => accountShell(fixtureProfileNoPhoto),
    ),
    GalleryState(
      id: 'username-only',
      label: 'No name, no email',
      api:
          'UserDto with only id and username: the display name falls back to '
          'the username, the email line to "No email" and the initials to '
          'the first two letters of the username',
      builder: (_) => accountShell(fixtureProfileNameless),
    ),
  ],
  groups: const [
    ElementGroup(
      name:
          'Identity block: display name (first and last name, else username), '
          'email or "No email", "@username", profile picture or initials',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/app/(protected)/settings/profile/'
          'profile-settings-content.tsx; src/shared/lib/person-name.ts '
          '(personDisplayName, personInitials)',
    ),
    ElementGroup(
      name: 'Entry labels "Personal Info" and "Security"',
      provenance: Provenance.verified,
      source: 'car-rental-web src/app/(protected)/settings/layout.tsx',
    ),
    ElementGroup(
      name: 'Entry label "My Damages"',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/app/(protected)/damages/[id]/'
          'my-damage-detail-content.tsx (breadcrumb)',
    ),
    ElementGroup(
      name: '"Log out" button and its behaviour',
      provenance: Provenance.verified,
      source:
          'lib/src/features/home/presentation/account_placeholder.dart '
          '(existing Log out label and callback)',
    ),
    ElementGroup(
      name:
          'Which entries the Account tab has (Profile, Security, My damages) '
          'and that it replaces the placeholder',
      provenance: Provenance.verified,
      source:
          'Slice S6 brief: F-08 and F-09 entry points; D-10 (Account tab) and '
          'D-21 (account data lives on the Account tab)',
    ),
    ElementGroup(
      name: 'Layout: header card, one grouped list of entries, Log out below',
      provenance: Provenance.proposed,
      source: 'Presentation detail not fixed by a decision',
    ),
  ],
  notRendered: const [
    'Payment Methods entry: the web has a Payment Methods settings page '
        'that only explains how cards are handled; whether the Account tab '
        'has it is open decision O-17',
    'Settings title and description of the web layout ("Settings", "Manage '
        'your account settings and preferences"): the tab itself is the '
        'settings area',
  ],
);
