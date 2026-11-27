import 'package:car_rental_mobile/src/app/main_shell.dart';
import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:car_rental_mobile/src/dev_gallery/rental_fixture_data.dart';
import 'package:car_rental_mobile/src/features/rentals/domain/rental_rules.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_cancel_dialog.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_list_screen.dart';
import 'package:flutter/widgets.dart';

void _noop() {}

void _noopTab(RentalTab tab) {}

void _noopRental(Object rental) {}

void _noopAction(RentalAction action, Object rental) {}

Widget rentalListBody(RentalListViewState state) {
  return RentalListScreen(
    state: state,
    onTabChanged: _noopTab,
    onRetry: _noop,
    onBrowseCars: _noop,
    onOpenRental: _noopRental,
    onAction: _noopAction,
    onKeepRental: _noop,
    onConfirmCancel: _noop,
  );
}

Widget rentalListShell(RentalListViewState state) {
  return MainShell(
    currentTab: MainTab.rentals,
    onSelectTab: (_) {},
    body: rentalListBody(state),
  );
}

RentalListViewState _ready({
  RentalTab tab = RentalTab.all,
  CancelDialogState? dialog,
}) {
  return RentalListViewState(
    today: rentalFixtureToday,
    rentals: fixtureRentals,
    tab: tab,
    cancelDialog: dialog,
  );
}

final rentalListScreen = GalleryScreen(
  id: 'rental-list',
  title: 'My rentals',
  area: 'Rentals',
  states: [
    GalleryState(
      id: 'default',
      label: 'Default (all statuses)',
      api:
          'GET /api/v1/rentals/me, PageResponseRentalResponse (page, size, '
          'totalElements, totalPages; default size 20, maximum 100). The '
          'fixture holds one rental per RentalStatus (REQUESTED, CONFIRMED '
          'unpaid with the pay window open and not yet open, CONFIRMED with '
          'AUTHORIZED payment, IN_USE, RETURNED) and CANCELLED by CUSTOMER, '
          'SYSTEM and ADMIN. Refreshes on pull and on app resume',
      builder: (_) => rentalListShell(_ready()),
    ),
    GalleryState(
      id: 'upcoming-tab',
      label: 'Upcoming tab',
      api:
          'Same response, filtered on the device: REQUESTED or CONFIRMED '
          'with startDate today or later',
      builder: (_) => rentalListShell(_ready(tab: RentalTab.upcoming)),
    ),
    GalleryState(
      id: 'cancelled-tab',
      label: 'Cancelled tab',
      api:
          'Same response, filtered on the device: CANCELLED with the '
          'cancelledBy line and the optional reason',
      builder: (_) => rentalListShell(_ready(tab: RentalTab.cancelled)),
    ),
    GalleryState(
      id: 'cancel-confirm',
      label: 'Cancel confirm',
      api:
          'Cancel on a REQUESTED card opens the confirmation; '
          'POST /api/v1/rentals/1042/cancel is sent only after Yes, Cancel '
          'Rental',
      builder: (_) => rentalListShell(
        _ready(
          dialog: CancelDialogState(
            rental: rentalRequested,
            variant: CancelDialogVariant.list,
          ),
        ),
      ),
    ),
    GalleryState(
      id: 'loading',
      label: 'Loading',
      api: 'GET /api/v1/rentals/me in flight; skeletons',
      builder: (_) => rentalListShell(
        RentalListViewState(
          today: rentalFixtureToday,
          status: RentalListStatus.loading,
        ),
      ),
    ),
    GalleryState(
      id: 'empty',
      label: 'Empty',
      api: '200 with content [] and totalElements 0',
      builder: (_) =>
          rentalListShell(RentalListViewState(today: rentalFixtureToday)),
    ),
    GalleryState(
      id: 'tab-empty',
      label: 'Empty tab',
      api:
          '200 with rentals, none matching the Active tab (no rental is '
          'IN_USE)',
      builder: (_) => rentalListShell(
        RentalListViewState(
          today: rentalFixtureToday,
          rentals: [rentalReturned, rentalCancelledByCustomer],
          tab: RentalTab.active,
        ),
      ),
    ),
    GalleryState(
      id: 'error',
      label: 'Error',
      api: 'No response, timeout, 401 after refresh failed, or 5xx',
      builder: (_) => rentalListShell(
        RentalListViewState(
          today: rentalFixtureToday,
          status: RentalListStatus.failure,
        ),
      ),
    ),
  ],
  groups: const [
    ElementGroup(
      name: 'Heading "My Rentals" and "View and manage your rental history"',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/app/(protected)/rentals/my-rentals-content.tsx',
    ),
    ElementGroup(
      name: 'Stat tiles "Total Rentals" and "Active Trips"',
      provenance: Provenance.verified,
      source: 'car-rental-web src/features/manage-rentals/ui/rental-stats.tsx',
    ),
    ElementGroup(
      name:
          'Tabs All, Active, Upcoming, Completed, Cancelled with counts, '
          'and the per-tab empty titles and texts, Browse Cars on All',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/entities/rental/lib/utils.ts (RENTAL_TABS, '
          'isUpcomingRental); src/features/manage-rentals/ui/rental-tabs.tsx '
          'and rental-list.tsx. Loading every page and filtering on the '
          'device follows the web',
    ),
    ElementGroup(
      name:
          'Card: reference CR-000123, car name, status badge (Requested, '
          'Confirmed, In use, Returned, Cancelled), dates, "N days", total '
          'price, cancelled-by line and reason, payment note',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/features/manage-rentals/ui/rental-card.tsx; '
          'src/entities/rental/ui/*; API RentalResponse and RentalStatus '
          '(REQUESTED, CONFIRMED, IN_USE, RETURNED, CANCELLED) and '
          'CancelledBy (CUSTOMER, ADMIN, SYSTEM)',
    ),
    ElementGroup(
      name:
          'Card actions: View Details, Cancel (Requested), Pay Now '
          '(Confirmed and unpaid, disabled with "Payment opens on ..." before '
          'the window), Book Again (Returned)',
      provenance: Provenance.verified,
      source:
          'car-rental-web src/entities/rental/lib/utils.ts getActionButtons. '
          'Pay Now opens pay-rental. The web offers Cancel only on Requested; '
          'the app also offers it on Confirmed',
    ),
    ElementGroup(
      name:
          'Cancel confirmation: title, text, Vehicle, Dates, Total, Keep '
          'Rental, Yes, Cancel Rental',
      provenance: Provenance.verified,
      source: 'car-rental-web my-rentals-content.tsx AlertDialog',
    ),
    ElementGroup(
      name: 'Error "Failed to load rentals", its text and "Try again"',
      provenance: Provenance.verified,
      source: 'car-rental-web my-rentals-content.tsx and error-message.tsx',
    ),
    ElementGroup(
      name:
          'Guest state of the Rentals tab: the sign-in prompt, '
          'unchanged',
      provenance: Provenance.verified,
      source: 'same prompt as the car-list state rentals-guest',
    ),
    ElementGroup(
      name:
          'Layout: image strip, card order, tab strip, stat tiles in one '
          'row, status badge colours from existing tokens (info maps to '
          'primary-subtle)',
      provenance: Provenance.proposed,
      source: 'Presentation detail with no web equivalent',
    ),
  ],
  notRendered: const [
    'Numbered pagination (web); the list scrolls',
    'Converted prices',
    'Pull-to-refresh hint: refresh on pull and on resume, no visible text',
    'Cancel progress and failure on the list: the web uses toasts; a '
        'failed cancel is shown on the detail screen',
  ],
);
