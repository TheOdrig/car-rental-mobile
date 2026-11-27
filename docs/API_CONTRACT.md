# API contract

The app consumes the [Car Rental API](https://github.com/TheOdrig/car-rental-api). It does not use a generated client. The Dio adapters are hand-written, and a pinned copy of the API's published contract keeps them honest.

## The pinned snapshot

[`contracts/backend/v1/`](../contracts/backend/v1) holds three files:

| File | Content |
| --- | --- |
| `openapi.json` | The API's OpenAPI document, copied from `openapi/openapi.json` in the API repository |
| `endpoint-inventory.txt` | Each operation with its required access level (`PUBLIC`, `AUTHENTICATED`, `USER` or `ADMIN`), copied from `openapi/endpoint-inventory.txt` |
| `provider-pin.json` | The provider, the provider commit the files were copied from, the date, and a SHA-256 for each file |

As of 2026-11-27 the pin is the API commit `6466dce9a8f7e69030b23aea8f919313656ac1a5` (API release 3.0.0), pinned on 2026-11-21. The OpenAPI file declares API version 1.0 under `/api/v1`. The inventory lists admin operations too; the app only uses customer operations.

`.gitattributes` marks `contracts/**` as `-text` so the hashes do not depend on line-ending conversion.

## Why a pin, and why hand-written adapters

A mobile client cannot assume the API changes in step with installed builds. Pinning makes a contract change something the developer adopts on purpose: the files change only when someone re-pins, and the gate fails if they change any other way. Hand-written adapters keep the domain models free of wire-format details and let each adapter map problem codes to the app's own failure types. The trade-off is that the adapters can drift from the contract without a generator noticing, which the adapter contract test below addresses.

## What the checks do

- **Hash check.** [`tool/check-backend-contract.ps1`](../tool/check-backend-contract.ps1) (run by the [gate](TESTING.md#the-gate)) hashes each pinned file and compares it with `provider-pin.json`. A mismatch or a missing file fails.
- **Drift report.** The same script looks for a sibling `../car-rental-api` checkout (or the directory in `CAR_RENTAL_API_DIR`, or the `-ProviderDirectory` parameter) and compares the provider's current files with the pinned hashes. A difference is a warning only. It tells you that the provider moved on, not that the app is broken.
- **Adapter contract test.** [`test/contract/adapter_contract_test.dart`](../test/contract/adapter_contract_test.dart) reads the pinned `openapi.json` and asserts that:
  - every response field the adapters read exists on its schema,
  - every request field the adapters send exists on its schema,
  - the enum values the adapters map are still declared,
  - every path and method the adapters call exists.

  The field and endpoint lists in the test are maintained by hand next to the adapters, so a new adapter field needs a new entry there. The test checks that the lists name only schemas that exist.

## Re-pin to a newer API

1. In the API checkout, make sure the committed `openapi/openapi.json` and `openapi/endpoint-inventory.txt` are current (the API repository regenerates them with `scripts/update-contract.sh` and verifies them in its own tests).
2. Copy both files over the ones in `contracts/backend/v1/`.
3. Update `provider-pin.json`: the provider commit, the `pinnedOn` date and the SHA-256 of each file. A hash can be computed with `Get-FileHash -Algorithm SHA256`.
4. Run `flutter test test/contract` to see which fields, enum values or endpoints the adapters rely on that changed, and adapt the adapters and their tests.
5. Run the full [gate](TESTING.md#the-gate). If the API is running locally, run the [smoke scripts](TESTING.md#live-smoke-scripts) too.

Behaviour the contract does not capture, such as a response that differs from the documented body, is found by the smoke scripts or on a device. The smoke scripts found, for example, that the damage photo URL lookup answers plain text although the contract lists a JSON string, which is why the app reads the photo URL from the damage payload instead.
