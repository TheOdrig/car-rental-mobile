# Architecture

How the Car Rental mobile client is organised and why. The app is a Flutter customer client for the [Car Rental API](https://github.com/TheOdrig/car-rental-api); admin features stay on the [web client](https://github.com/TheOdrig/car-rental-web). Statements below describe the code at the time of writing and name the file or test that backs them.

## Layers

```mermaid
graph TD
    main[lib/main.dart] --> app[src/app: config, GetIt composition, router, shell]
    app --> features
    subgraph features [src/features/feature]
        pres[presentation: screens, widgets, copy] --> appl[application: cubits]
        appl --> dom[domain: models, rules, repository interfaces]
        data[data: Dio adapters, plugins] --> dom
    end
    features --> shared[src/shared: theme, presentational primitives, formatters]
    features --> network[src/network: Dio factory, authorized interceptor, token interfaces]
```

| Location | Responsibility |
| --- | --- |
| `lib/main.dart` | Startup only: install diagnostics, read config, register dependencies, run the app |
| `lib/src/app/` | Composition: `AppConfig`, GetIt registrations (`composition.dart`), `GoRouter` (`router.dart`), the three-tab shell |
| `lib/src/features/<feature>/` | One product area: `auth`, `catalog`, `rentals`, `payments`, `profile`, `damages`. Each has `domain`, `data`, `application` and `presentation` |
| `lib/src/shared/` | Theme tokens and presentational primitives with no feature logic (skeletons, state views, banners, badges, network image, formatters) |
| `lib/src/network/` | Dio factory, `AuthorizedInterceptor`, and the `TokenStore` and `TokenRefresher` interfaces. The adapters that implement them live in features |
| `lib/src/diagnostics/` | Bounded local diagnostics and the error bridge |
| `lib/src/dev_gallery/`, `lib/dev_gallery_main.dart` | A preview gallery with fixtures, never reachable from production code |

State management is `flutter_bloc` (cubits), dependency injection is `get_it`, routing is `go_router`, and HTTP is `dio`. Cubits depend on repository interfaces from `domain/`; the Dio adapters in `data/` implement them.

### Dependency rules

[`test/architecture_boundaries_test.dart`](../test/architecture_boundaries_test.dart) scans every import under `lib/` and fails on a violation. The test also contains a sample import for each rule to prove that the rule can fail.

- Features do not import `src/app/`.
- A feature does not import another feature's `data/`. Cross-feature `presentation/` imports are limited to an explicit allow-list of shared pieces such as the secure image widgets.
- `domain/` imports no Flutter UI, Dio, `data/` or `presentation/`.
- `presentation/` does not import Dio.
- `shared/` imports no feature and no `src/app/`.
- `flutter_stripe` and `image_picker` are imported only from a feature's `data/` layer, so no screen touches a plugin API directly.

[`tool/check.ps1`](../tool/check.ps1) adds one more rule: production code outside `lib/src/dev_gallery/` must not mention the gallery or its fixtures.

## Composition

`registerDependencies` in [`composition.dart`](../lib/src/app/composition.dart) wires everything into a GetIt locator. Three named Dio instances exist:

| Instance | Used for | Bearer |
| --- | --- | --- |
| `auth` | Login, register, refresh, logout | never |
| `authorized` | Rentals, payments, profile, damages and the secure image loader for API files | attached by `AuthorizedInterceptor` |
| `public` | Catalog endpoints and images from other origins | never |

Cubits are factories created by the router (or lazily by a screen), so a screen owns the lifetime of its state. `SessionCubit` and the small change signals (`RentalsChanges`, `ProfileChanges`, `DamagesChanges`) are singletons.

## Routing and guards

The shell is a `StatefulShellRoute` with three tabs: Cars, Rentals and Account. The app opens on the car list without a sign-in.

- `resolveRedirect` is a pure function of the session state and the location. While the session is unknown or restoring, every location redirects to the splash. A signed-out session browses freely, and only the protected routes redirect to `/login?from=...`: the rental request, rental detail and pay pages, the profile, security and damage pages. A signed-in session leaves the splash for the car list.
- The `from` return target is validated by `AppRoutes.safeReturn`: it must be an in-app path, not `//`, not the splash and not an auth route. Ids in paths must be positive integers that fit an `int`, otherwise the route falls back to the list.
- Auth screens are pushed over the page they came from and popped after sign-in, so back navigation is preserved.
- GoRouter does not re-run the redirect for imperatively pushed routes. The pushed request, detail, pay, profile, security and damage pages are therefore wrapped in a guard that listens to `SessionCubit`; on a forced sign-out it goes to login with the page as the return target, and after login the stack is rebuilt.

Router behaviour is covered by [`test/src/app/router_test.dart`](../test/src/app/router_test.dart) and the wired tests under `test/features/*/presentation/`.

## Auth and session

```mermaid
sequenceDiagram
    participant UI as Screen / repository
    participant I as AuthorizedInterceptor
    participant V as TokenVault (secure storage)
    participant A as Auth API
    UI->>I: request to the API origin
    I->>V: read tokens
    alt access token expired or within 30 s
        I->>A: refresh (one shared in-flight future)
        A-->>I: new access and refresh tokens
        I->>V: rotate, only if the epoch is unchanged
    end
    I->>UI: forward with Authorization: Bearer
    Note over I: on a 401, refresh once and retry once
```

- **Token store.** `TokenVault` stores the access token, the rotating refresh token and the expiry in `flutter_secure_storage`. It implements the `TokenStore` interface from `src/network/`; `AuthApi`, on the plain Dio, implements `TokenRefresher`.
- **Single-flight refresh.** All refreshes share one in-flight future, so concurrent requests produce one refresh call.
- **Epoch.** Clearing the store and writing a new login bump an epoch counter. A refresh result is persisted only if the epoch is unchanged since the refresh started, so a logout or a new login during a refresh is never overwritten. A refresh that loses this race throws `SessionSupersededException`.
- **Rejected refresh.** If the API rejects the refresh token, the vault is cleared and `SignedOutSignal` fires; `SessionCubit` moves to signed-out and the router reacts. Network or server failures during a refresh do not sign the user out.
- **Retry.** A 401 on an eligible request triggers a refresh and exactly one retry. Auth endpoints (`/api/v1/auth/`) are never intercepted.
- **Bearer only on the API origin.** The interceptor compares scheme, host and port with the configured base URL and sends the token nowhere else.
- **Restore.** On a network or server failure while restoring the session, the splash retries silently three times with a short back-off and keeps the stored tokens; a real rejection clears them and ends on login.
- **Password change.** After a successful change the app shows the confirmation, signs out (the API revokes every refresh token) and opens login. The sign-out runs only if the token epoch is unchanged.

The interceptor is tested in [`test/network/authorized_interceptor_test.dart`](../test/network/authorized_interceptor_test.dart).

## Networking and contract

Adapters are hand-written against a pinned OpenAPI snapshot; there is no generated client. Failures are mapped to sealed failure types per feature (for example `RentalFailure`, `PaymentFailure`), and screens map those to approved copy. The app never shows a status code or a raw exception. See [API contract](API_CONTRACT.md).

Timeouts are 10 s connect, 15 s send and 20 s receive (`createDio`).

## Uncertain writes

Some writes can be lost after they were sent: a timeout or dropped connection after the request left the device, or a gateway answer such as 408, 502, 504 or 520 to 524, or a 2xx body that cannot be parsed. The app treats the outcome as unknown and never blindly retries.

- **Rental request.** The API has no idempotency key for rental requests, so none is sent. The request cubit keeps the submit button paused and reconciles by reading my rentals (same car and dates, not cancelled, created shortly before the send), immediately, on app resume, and on a "Check again" action. A match turns the screen into the success state.
- **Payment intent.** The endpoint is idempotent, so a lost answer is safe to repeat. Reading the payment status after a lost answer is an uncertain failure because the state is then unknown.
- **Damage dispute.** After an uncertain write the cubit reads the report and counts a disputed or resolved status as sent.
- **Password change.** An uncertain change cannot be reconciled by a read. The form stays, and a retry may answer that the current password is wrong if the first attempt landed. This is a known residual limit.

## Payments

`PaymentSheetGateway` is an interface in `domain/`. `StripePaymentSheetGateway` in `data/` is the only code that imports `flutter_stripe`; it sets the publishable key from the intent result and runs the PaymentSheet with the client secret. Card data never reaches app code, and no Apple Pay, Google Pay or merchant identifier is configured.

`PayRentalCubit` decides what to do after creating the intent:

- An intent that is already authorized or captured (what the API's dev stub returns) goes straight to the authorized state without opening a sheet. The app never simulates a payment success.
- An unsecured intent whose publishable key is not a `pk_test_` key shows "Payments are not configured".
- Otherwise it presents the sheet once. After completion it polls the payment status (immediately, then after 1 s, 2 s, then every 4 s, capped at 30 s) until authorized, captured or failed. At the cap it shows a confirming state with a Refresh status action.
- A failed status is final only after two reads at least 10 s apart (the API syncs about every 10 s) or at the poll cap.
- Only one operation runs at a time, and "Try again" re-reads the status first so it never starts a new attempt on an already secured payment.

Cancelling a confirmed rental reads the payment status, shows the outcome (hold released, nothing taken, or full refund), and posts the cancel only if the status and the shown outcome still match. The API has no expected-status guard, so a change in the milliseconds between that read and the POST cannot be detected by the client.

## Secure images

`SecureImageBuilder` is the single seam screens use for avatars and damage photos. `DioSecureImageLoader` resolves relative URLs against the API base and sends the bearer only when the URL is on the API origin and under `/api/v1/files/`. Every other URL, such as a presigned object-storage URL, goes through the plain Dio without an Authorization header. Cleartext http is refused in release builds, non-image content types fail, and the loader streams with a 20 MB cap. Images decode at their laid-out size times the device pixel ratio.

## Refresh policy

There are no push notifications; the API has no device-token endpoints. Status is pulled:

- pull-to-refresh on lists and details,
- a refresh when the app resumes (`RefreshOnResume`),
- a quiet 30 s refresh (`PeriodicRefresh`) while the rental detail or My rentals screen is visible, in the foreground, and the rental is waiting on an administrator. It shows no spinner and keeps the data on failure.
- small broadcast signals (`RentalsChanges`, `ProfileChanges`, `DamagesChanges`) so that a created, cancelled or paid rental, or a changed avatar, updates open screens without a second fetch.

## Diagnostics

The app has no external crash-reporting service. `BootstrapDiagnostics` installs `FlutterError.onError` and `PlatformDispatcher.onError` and, on the web, a guarded zone. `LocalDiagnostics` keeps a bounded in-memory list (50 entries) with the event, the error type and at most six app-owned stack frames (file and line). It records no messages, user content or URLs. In a release build a calm fallback widget replaces the red error screen. A configuration failure at startup shows a startup error screen instead of crashing.

## Configuration

`AppConfig` reads `CAR_RENTAL_API_BASE_URL` (required) and `CAR_RENTAL_PAY_ENABLED` (default `true`) from dart-define. A release build refuses a non-https base URL, and the Android release build refuses to sign without a key file. See [Development](DEVELOPMENT.md).

## Where each rule is checked

| Rule | Check |
| --- | --- |
| Import boundaries | [`architecture_boundaries_test.dart`](../test/architecture_boundaries_test.dart) |
| Token refresh, epoch, bearer scope | [`authorized_interceptor_test.dart`](../test/network/authorized_interceptor_test.dart) |
| Config and release URL rules | [`app_config_test.dart`](../test/src/app/app_config_test.dart), [`app_config_release_test.dart`](../test/app_config/app_config_release_test.dart) |
| Contract fields, enums and endpoints | [`adapter_contract_test.dart`](../test/contract/adapter_contract_test.dart) |
| Diagnostics | [`local_diagnostics_test.dart`](../test/diagnostics/local_diagnostics_test.dart), [`bootstrap_diagnostics_test.dart`](../test/diagnostics/bootstrap_diagnostics_test.dart) |
| Secure image loading | [`dio_secure_image_loader_test.dart`](../test/features/profile/data/dio_secure_image_loader_test.dart) |
| Payment flow | [`pay_rental_cubit_test.dart`](../test/features/payments/application/pay_rental_cubit_test.dart) |
