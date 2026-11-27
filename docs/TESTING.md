# Testing

There is no hosted CI. The local gate is the check, and a pre-push hook runs it.

## The gate

```powershell
pwsh -File tool/check.ps1
```

[`tool/check.ps1`](../tool/check.ps1) runs these steps in order and stops at the first failure:

1. **Isolation check.** Production startup and every file outside `lib/src/dev_gallery/` must not mention the dev gallery or its fixtures.
2. **SDK pin.** [`tool/assert-sdk.ps1`](../tool/assert-sdk.ps1) requires Flutter 3.47.6 and Dart 3.13.5.
3. **Contract hash.** [`tool/check-backend-contract.ps1`](../tool/check-backend-contract.ps1) fails if a pinned contract file no longer matches its SHA-256 in `provider-pin.json`. If a sibling `car-rental-api` checkout is present it also reports (as a warning, not a failure) whether the provider files changed since the pin. See [API contract](API_CONTRACT.md).
4. **Format.** `dart format --set-exit-if-changed lib test tool`.
5. **Analyze.** `flutter analyze` with `flutter_lints` and the rules in [`analysis_options.yaml`](../analysis_options.yaml).
6. **Tests.** `flutter test`.

### Pre-push hook

[`.githooks/pre-push`](../.githooks/pre-push) runs the gate before every push. Enable it once per clone with `git config core.hooksPath .githooks`. A failing check blocks the push; `git push --no-verify` bypasses it.

## Test layers

| Layer | Where | What it checks |
| --- | --- | --- |
| Unit | `test/features/*/domain`, `test/features/*/data` | Domain rules, failure mapping and each Dio adapter against a fake HTTP layer (`test/support/fake_http.dart`) |
| Cubit | `test/features/*/application` | State transitions with `bloc_test` and fake repositories, including the uncertain-write, polling and cancel flows |
| Widget | `test/features/*/presentation` | Screens and dialogs from view state, with the approved copy |
| Wired | `*_wired_test.dart` | Screens connected to cubits and the router with fake repositories: navigation, guards, return targets |
| Network | `test/network` | The authorized interceptor: single-flight refresh, epoch, retry, bearer scope |
| Gallery | `test/dev_gallery` | Every gallery screen and state builds |
| Accessibility sweep | `test/accessibility` | Every gallery state in light and dark at 390 x 844 against Flutter's tap-target, label and text-contrast guidelines, plus text scale 2.0 and landscape without overflow |
| Architecture boundaries | `test/architecture_boundaries_test.dart` | Import rules between layers and features, with a sample proving each rule can fail |
| OpenAPI adapter contract | `test/contract/adapter_contract_test.dart` | Fields, enum values and endpoints the adapters use still exist in the pinned OpenAPI |
| Config and diagnostics | `test/src/app`, `test/app_config`, `test/diagnostics` | Base URL parsing and the release https rule; bounded diagnostics |

Shared fakes live in `test/support/`. `phone_harness.dart` pumps a screen at phone size.

## Test count

As of 2026-11-27 (Flutter 3.47.6): 2632 tests pass, measured with `flutter test` at the commit that added this page. The number changes with every test added, so treat it as a snapshot.

## Live smoke scripts

The scripts in [`tool/`](../tool) run the real adapters against a running API. They are not part of the gate, because they need the API stack.

| Script | Covers | Needs |
| --- | --- | --- |
| `smoke_auth.dart` | Register, login, refresh, logout | The API |
| `smoke_catalog.dart` | Search, filter options, detail, similar cars, availability calendar, price preview | The API |
| `smoke_rentals.dart` | Rental request, list, detail, cancel | The API |
| `smoke_payments.dart` | Payment intent and status, window rules, cancel of a confirmed rental | The API and the seeded admin password for the admin half |
| `smoke_profile_damages.dart` | Profile, password, avatar, damages and dispute | The API and the seeded admin password for the admin half |

```powershell
dart run tool/smoke_auth.dart
dart run tool/smoke_payments.dart http://127.0.0.1:8082
```

The base URL defaults to `http://127.0.0.1:8082`. Every script refuses to run against a non-loopback host, and they create synthetic users. The two scripts with an admin half take the admin password from the `SMOKE_ADMIN_PASSWORD` environment variable (or a hidden prompt), and without it they run the customer-only checks and exit with code 3 (partial) instead of reporting a pass. Run them only against a disposable local stack, because they create rentals, payments and damage reports.

## What the checks do not establish

The tests run on the Dart VM and in the widget test harness. They do not show behaviour on a physical device, the real Stripe PaymentSheet (card entry, 3-D Secure), presigned object-storage photos, or an R8-minified release build on a phone. Those need manual runs; see the status in the [README](../README.md#project-status).
