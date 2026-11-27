# Development

How to set up, run and build the app locally. Commands are PowerShell; the repository is developed on Windows with an Android target. The gate script and the helper scripts under `tool/` are PowerShell 7 (`pwsh`).

## Prerequisites

| Tool | Version | Notes |
| --- | --- | --- |
| Flutter | 3.47.6 (stable) | Pinned. [`tool/assert-sdk.ps1`](../tool/assert-sdk.ps1) fails on any other version |
| Dart | 3.13.5 | Ships with that Flutter release |
| Android SDK, JDK 17 | | The Gradle build targets Java 17 |
| PowerShell 7 | | Runs the gate and the helper scripts |
| Docker | | Only to run the sibling API locally |
| Python 3 with `resvg-py` | optional | Only to regenerate the brand mark |

Install the dependencies once:

```powershell
flutter pub get
git config core.hooksPath .githooks
```

The second line enables the [pre-push hook](TESTING.md#pre-push-hook).

## Configuration

The API base URL is a compile-time define, `CAR_RENTAL_API_BASE_URL`, passed with `--dart-define-from-file`:

| File | Value | Use |
| --- | --- | --- |
| [`config/dev.json`](../config/dev.json) | `http://10.0.2.2:8082` | Android emulator reaching the API on the host |
| [`config/prod.json`](../config/prod.json) | `https://api.example.com` | A placeholder; replace it for a real deployment |

A missing, malformed or (in a release build) non-https URL stops startup with a startup error screen that names the problem. `CAR_RENTAL_PAY_ENABLED` (default `true`) can be set to `false` with `--dart-define=CAR_RENTAL_PAY_ENABLED=false` to hide the Pay entry.

## Run the API locally

The app talks to the [Car Rental API](https://github.com/TheOdrig/car-rental-api). In a checkout of it:

```powershell
docker compose up --build
```

This starts PostgreSQL and the API with the `dev` profile on port 8082, with seed data and a stub payment gateway. Customers can register from the app. Remove the stack and its data with `docker compose down -v`.

## Run the app

### Android emulator

```powershell
flutter run --dart-define-from-file=config/dev.json
```

The emulator reaches the host through `10.0.2.2`. Debug and profile builds allow cleartext http to `10.0.2.2`, `127.0.0.1` and `localhost` only (see the debug and profile network security configs under `android/app/src/`); release builds do not.

### USB phone

Forward the API port over adb and point the app at loopback:

```powershell
adb reverse tcp:8082 tcp:8082
flutter run --profile --dart-define=CAR_RENTAL_API_BASE_URL=http://127.0.0.1:8082
```

A profile build avoids the debug banner and debug performance, which makes it the right build for clean screenshots.

Debug and profile builds get an application id suffix `.dev` (`com.akif.car_rental_mobile.dev`) and can be installed beside a release build.

### Payments in development

The dev API profile uses a stub gateway, so a payment intent comes back already authorized and the app skips the PaymentSheet and shows the authorized state. Running the real PaymentSheet needs the API's production profile with Stripe test keys. The app accepts only `pk_test_` publishable keys; anything else shows "Payments are not configured". This repository's checks do not exercise the real PaymentSheet on a device.

## Dev gallery

The gallery renders every screen state from fixtures with no API, in a browser:

```powershell
pwsh -File tool/run-preview.ps1
```

It serves `lib/dev_gallery_main.dart` on `http://127.0.0.1:5180`. The script refuses to start if the port is taken and never kills a process. The gallery is also what the [widget and accessibility tests](TESTING.md#test-layers) iterate over, so adding a state there gives it test coverage.

## Release builds

Release builds are signed with an upload key from `android/key.properties`, which is never committed (it is git-ignored together with `*.jks` and `*.keystore`):

```properties
storeFile=../upload-keystore.jks
storePassword=...
keyAlias=...
keyPassword=...
```

`storeFile` is resolved relative to the `android/` directory. If the file or one of the four keys is missing, a release build fails with an explanatory Gradle error instead of falling back to the debug key. Then:

```powershell
flutter build appbundle --release --dart-define-from-file=config/prod.json
```

The release build type uses R8 with [`proguard-rules.pro`](../android/app/proguard-rules.pro) for the Stripe SDK. The release APK or bundle has not been published anywhere.

## Brand mark

The launcher icon, adaptive icon layers and splash glyphs come from one SVG master, [`assets/brand/car_mark.svg`](../assets/brand/car_mark.svg):

1. `python tool/brand/render_brand.py` (needs `resvg-py`) renders `assets/brand/icon*.png` and writes the splash vector drawables under `android/app/src/main/res/drawable/`.
2. `dart run flutter_launcher_icons` generates the Android launcher icons from those PNGs, using the `flutter_launcher_icons` section of [`pubspec.yaml`](../pubspec.yaml).

Both steps are only needed when the mark changes; the outputs are committed.

## Project layout

| Path | Contents |
| --- | --- |
| `lib/` | App source, see [Architecture](ARCHITECTURE.md) |
| `test/` | Tests, see [Testing](TESTING.md) |
| `tool/` | Gate, contract check, preview runner, live smoke scripts, brand renderer |
| `config/` | dart-define files |
| `contracts/backend/v1/` | Pinned API snapshot, see [API contract](API_CONTRACT.md) |
| `android/`, `ios/`, `web/` | Platform folders. Only Android is built and used; see the status in the [README](../README.md#project-status) |
| `assets/brand/` | Brand mark and icon sources |
