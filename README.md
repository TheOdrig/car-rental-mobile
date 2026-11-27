<div align="center">

<img src="assets/brand/icon_play_512.png" width="96" alt="Car Rental app icon">

# Car Rental Mobile

**The customer app for a car rental platform: find a car, request it, pay and follow the rental from your phone.**

![Flutter 3.47.6](https://img.shields.io/badge/Flutter-3.47.6-02569B?logo=flutter&logoColor=white)
![Dart 3.13.5](https://img.shields.io/badge/Dart-3.13.5-0175C2?logo=dart&logoColor=white)
![Platform Android](https://img.shields.io/badge/platform-Android-3DDC84?logo=android&logoColor=white)
![Tests 2632](https://img.shields.io/badge/tests-2632-brightgreen)
[![MIT licence](https://img.shields.io/badge/licence-MIT-blue)](LICENSE)

</div>

A Flutter client for the [Car Rental API](https://github.com/TheOdrig/car-rental). Customers browse and filter the fleet, check availability and price, request a rental, pay with Stripe, and follow it through confirmation, pickup and return. The web client, [car-rental-web](https://github.com/TheOdrig/car-rental-web), covers the same customer flows plus the admin side.

This is a portfolio project, built to show how a Flutter client is structured, kept in step with an API contract and verified. It is not published to any store, and Stripe runs in test mode only.

| Cars | Car detail | My rentals |
| --- | --- | --- |
| <img src="docs/screenshots/01-cars-light.png" width="220" alt="Car list with search and filters"> | <img src="docs/screenshots/02-car-detail-light.png" width="220" alt="Car detail with availability calendar and price preview"> | <img src="docs/screenshots/03-rentals-light.png" width="220" alt="My rentals grouped by status"> |

| Rental detail | Damage report | Account |
| --- | --- | --- |
| <img src="docs/screenshots/04-rental-detail-light.png" width="220" alt="Rental detail with payment status"> | <img src="docs/screenshots/05-damage-light.png" width="220" alt="Damage report with photos and a dispute action"> | <img src="docs/screenshots/06-account-light.png" width="220" alt="Account tab"> |

<details>
<summary>Dark theme</summary>

| Cars | Rental detail |
| --- | --- |
| <img src="docs/screenshots/01-cars-dark.png" width="220" alt="Car list in the dark theme"> | <img src="docs/screenshots/04-rental-detail-dark.png" width="220" alt="Rental detail in the dark theme"> |

</details>

Screenshots were taken from a phone running a profile build against the API from Docker Compose with its seed data.

## What it does

- **Browse and search** the fleet with debounced search, brand, body, transmission and fuel filters, four sort orders and infinite scroll. The app opens on the car list without signing in.
- **Check availability and price.** A booking calendar marks booked days, and a live price preview follows the selected dates.
- **Request a rental** with an optional note for the administrator. A request whose answer is lost is reconciled, never blindly repeated.
- **Pay with Stripe PaymentSheet** (test mode) once the rental is confirmed. The development API's stub gateway skips the sheet.
- **Follow and cancel rentals.** Status refreshes by pull, on resume and quietly while a rental waits on an administrator. Cancelling a confirmed rental states the payment outcome first: hold released, nothing taken, or full refund.
- **Manage the account:** profile, photo from the system picker, and password change.
- **Damage reports:** view reports with their photos in a zoomable viewer and dispute a charge.

## How it fits

```mermaid
graph LR
    M[Car Rental Mobile] -->|REST, bearer token| A[Car Rental API]
    W[Car Rental Web] -->|REST via its server| A
    M -.->|PaymentSheet| S[Stripe test mode]
```

The mobile app talks to the API directly and follows a pinned snapshot of its OpenAPI contract. The web client is a separate Next.js app.

## Stack

Flutter and Dart, `flutter_bloc`, `get_it`, `go_router`, `dio`, `flutter_secure_storage`, `flutter_stripe` and `image_picker`. Tests use `flutter_test`, `bloc_test` and `mocktail`. Versions are in [`pubspec.yaml`](pubspec.yaml).

## Quick start

You need Flutter 3.47.6 (Dart 3.13.5), an Android emulator or device, PowerShell 7 and Docker.

1. In a checkout of [car-rental-api](https://github.com/TheOdrig/car-rental), run `docker compose up --build`. The API starts on port 8082 with seed data and a stub payment gateway.
2. In this repository, run `flutter pub get`.
3. Start an Android emulator and run `flutter run --dart-define-from-file=config/dev.json`. The emulator reaches the API at `http://10.0.2.2:8082`.
4. Register an account in the app, pick a car and request a rental.

A USB phone, the dev gallery and signed release builds are covered in [Development](docs/DEVELOPMENT.md). The commands were checked against the scripts and configuration; the app was not launched while this README was written.

## Configuration

The API base URL is the compile-time define `CAR_RENTAL_API_BASE_URL`. [`config/dev.json`](config/dev.json) targets the emulator, and [`config/prod.json`](config/prod.json) holds a placeholder https URL; a release build refuses anything that is not https. `CAR_RENTAL_PAY_ENABLED` (default `true`) switches the Pay entry off. Release signing uses a git-ignored `android/key.properties`.

## Architecture

Feature-first layers (`domain`, `data`, `application`, `presentation`) under `lib/src/features/`, with shared widgets, networking and diagnostics beside them.

| Topic | What it does | Where |
| --- | --- | --- |
| Layer boundaries | An architecture test fails on forbidden imports, and only `data/` layers touch Stripe and the photo picker | [`architecture_boundaries_test.dart`](test/architecture_boundaries_test.dart) |
| Session | Rotating refresh token in secure storage, one shared refresh, a session epoch, bearer only on the API origin | [`authorized_interceptor.dart`](lib/src/network/authorized_interceptor.dart), [`authorized_interceptor_test.dart`](test/network/authorized_interceptor_test.dart) |
| Routing | Guests browse freely, protected routes return to the page after sign-in, a forced sign-out is handled on pushed pages | [`router.dart`](lib/src/app/router.dart), [`router_test.dart`](test/src/app/router_test.dart) |
| Uncertain writes | A request that may or may not have landed is reconciled by reading state, not retried | [`rental_request_cubit.dart`](lib/src/features/rentals/application/rental_request_cubit.dart), [`rental_request_cubit_test.dart`](test/features/rentals/application/rental_request_cubit_test.dart) |
| Payments | PaymentSheet behind a domain interface, polled status, no simulated success | [`pay_rental_cubit.dart`](lib/src/features/payments/application/pay_rental_cubit.dart), [`pay_rental_cubit_test.dart`](test/features/payments/application/pay_rental_cubit_test.dart) |
| API contract | Pinned OpenAPI snapshot with a hash check and an adapter contract test | [`contracts/backend/v1`](contracts/backend/v1), [`adapter_contract_test.dart`](test/contract/adapter_contract_test.dart) |
| Accessibility | Tap-target, label and contrast guidelines, text scale 2.0 and landscape over every dev gallery state | [`gallery_accessibility_test.dart`](test/accessibility/gallery_accessibility_test.dart) |

More in [Architecture](docs/ARCHITECTURE.md).

## Checks

```powershell
pwsh -File tool/check.ps1
```

The gate checks the SDK pin, the contract hash, formatting, analysis and the full test suite. A pre-push hook in `.githooks` runs it (`git config core.hooksPath .githooks`). There is no hosted CI; the local gate is the check. The test count in the badge is a snapshot, dated in [Testing](docs/TESTING.md#test-count). Live smoke scripts against a local API are described there too.

## Documentation

[Documentation index](docs/README.md): [Architecture](docs/ARCHITECTURE.md) · [Development](docs/DEVELOPMENT.md) · [Testing](docs/TESTING.md) · [API contract](docs/API_CONTRACT.md) · [UI guidelines](docs/UI_GUIDELINES.md) · [Design decisions](docs/DESIGN_DECISIONS.md)

## Project status

Portfolio project, Android first. What is and is not verified:

- Automated checks pass locally on the Dart VM and in the widget test harness.
- The real Stripe PaymentSheet (card entry, 3-D Secure, a declined card) has not been verified on a device. Against the development API the sheet is skipped.
- iOS is not built. The `ios/` folder is the generated Flutter template, and no Apple Pay is configured.
- Admin features stay on the web. A mobile Operations mode for administrators is planned as the next slice and is not built: pending requests to confirm or reject, today's pickups and returns, damage reports with camera photos at return, late returns and alerts.
- No push notifications, no localisation (English only) and no native OAuth sign-in yet.
- The app is not published to a store.

## Licence

[MIT](LICENSE)
