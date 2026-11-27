# Design decisions

The product and engineering decisions that shape the app, each with the reason and its consequence. Grouped by area. Implementation details are in [Architecture](ARCHITECTURE.md).

## Scope and platform

**Customer scope only; admin stays on the web in this release.** The app serves customers. Administrators confirm rentals, manage the fleet and handle damages in the [web client](https://github.com/TheOdrig/car-rental-web). A mobile Operations mode for the ADMIN role is planned as the next slice (S7): pending requests to confirm or reject, today's pickups and returns, damage reports with camera photos at return, late returns and alerts. It is planned, not built.

**Android first.** Development happens on a Windows host with Android devices. The `ios/` folder is the generated Flutter template and has never been built. Consequence: no Apple Pay, no merchant identifier, and an iOS build path is open work.

**English only, no localisation layer.** The web client is English only, and the app reuses its copy word for word where it exists. Strings live in per-feature copy classes, which keeps a later move to localisation mechanical.

**No push notifications.** The API has no device-token endpoints, so rental status is pulled: pull-to-refresh, refresh on app resume, and a quiet 30 s refresh while a rental that waits on an administrator is visible.

**No currency conversion.** Prices are shown in the currency the API returns, so the web client's display-currency picker is not ported.

## Architecture and contract

**Feature-first layers with enforced boundaries.** Each feature has `domain`, `data`, `application` and `presentation`. An architecture test enforces the import rules, including that only `data/` layers import `flutter_stripe` and `image_picker`.

**Hand-written Dio adapters against a pinned OpenAPI snapshot.** No generated client. Contract changes are adopted by re-pinning on purpose, and a contract test checks the fields, enum values and endpoints the adapters use. See [API contract](API_CONTRACT.md).

**Production code never reaches the dev gallery.** A gate step fails if it does, so fixtures cannot leak into a release build.

**No external crash reporting in this release.** A bootstrap error bridge keeps bounded local diagnostics with no user content and shows a calm fallback screen instead of a red error screen in release builds. Adding a hosted service stays a separate decision.

**Shared presentation layer.** Skeletons, state views, banners, badges, the network image and the money and date formatters live in `shared/`. Cross-feature presentation imports are limited by an allow-list in the boundary test. See [UI guidelines](UI_GUIDELINES.md).

## Auth and session

**Password auth with tokens from the JSON body.** The access token and a rotating refresh token are kept in secure storage. Native OAuth sign-in is not built: the API's OAuth flow redirects to a fixed web URL and has no PKCE, so it needs an API change first.

**Single-flight refresh with a session epoch.** Concurrent requests share one refresh, and a refresh result is written only if no logout or login happened meanwhile. Bearer tokens are sent only to the API origin.

**Browsing without signing in.** The app opens on the car list. Guests can pick dates and see a price preview; sign-in is asked only when starting a rental request. Rentals and Account show a sign-in prompt to guests.

**Reset password stays on the web.** Forgot-password works in the app and tells the user to finish the reset in the browser from the email link. There is no deep link and no mobile reset screen.

**Registration uses the API fields only.** No confirm-password field, terms checkbox or strength meter.

**Session restore tolerates a bad network.** On a network or server failure the splash retries three times with a short back-off and keeps the stored tokens before showing login. Only a real refresh rejection clears them.

## Catalog and rentals

**Server date rules are the client's date rules.** The earliest start is today in UTC, a rental is at most 30 days, and a 400 from the price preview is shown as an unavailable-dates message rather than as a daily-rate estimate. The estimate is kept for network and server failures.

**Infinite scroll with page size 12; no price filter; no date-range availability search.** The API's filter options give no price bounds, and the date-range search is deferred as an optional later filter.

**Lists load every page.** My rentals and My damages load all pages at size 100 and group on the device, so tabs and counts are exact.

**A rental request has an optional note to the administrator** (up to 1000 characters). There is no Driver Details card on the rental detail; account data lives on the Account tab.

**An uncertain rental request is never retried.** The API has no idempotency key for rental requests, so the app reconciles by reading my rentals instead. See [Architecture](ARCHITECTURE.md#uncertain-writes).

**Cancel follows the payment state.** The list cancels only requested rentals. The detail also cancels confirmed rentals and first states the payment outcome (hold released, nothing taken, or full refund) from the freshly read payment, with no claim about issuer timing. If the outcome changed since the dialog opened, the dialog is shown again instead of cancelling.

**The rental detail shows the base daily rate.** `originalPrice / days` rounded to the cent, so that the rate times the days equals the subtotal below it, with a note when the rate is not exact to the cent.

## Payments

**Stripe PaymentSheet on the existing PaymentIntent endpoint, test mode only.** The card is collected by Stripe, and card data never reaches app code. A publishable key that is not `pk_test_` shows "Payments are not configured".

**No simulated payment success in any build.** When the API's dev stub returns an already authorized intent, the sheet is skipped, as the web client does. A real sheet run needs the API's production profile with Stripe test keys.

**Authorized, not charged.** Payment is authorized at payment time and captured at pickup, so the app says "authorized".

**A 409 is read together with the rental.** A cancelled rental shows "Rental Cancelled"; "Already paid" is shown only when a re-read confirms the payment is secured; anything else shows the unavailable, try-again block.

**A failed payment status needs two reads.** The API syncs about every 10 s, so a polled failure is final only after two reads at least 10 s apart or at the poll cap.

## Profile and media

**Profile photo from the system photo picker only.** The type (JPEG, PNG, GIF, WebP) and the 5 MB limit are checked on the device before upload. No camera, crop or compression.

**Change password keeps the confirm field, which is never sent.** After success the app shows the message, signs out and opens login, because the API revokes every refresh token.

**No Payment Methods entry.** The API has no saved-card endpoints.

**One secure image seam.** Avatars and damage photos under `/api/v1/files/` load with an Authorization header, but only on the API origin. Other URLs, such as presigned storage URLs, carry no token.

**Damage photos are a two-column grid with a full-screen viewer** that supports pinch and double-tap zoom and paging between the report's photos. No download.

**Disputes show the API's message.** A rejected dispute shows "Failed to submit dispute" with the API message and re-reads the report.

## Quality and release

**Forms behave predictably.** Removing a photo asks for confirmation, leaving a profile form with unsaved changes asks to discard, and after the first submit field errors update as the user types.

**Layouts work in landscape and on wide screens.** There is no navigation rail, because the app is phone first.

**Release builds are explicit.** They are signed only with a git-ignored `android/key.properties` and fail when it is missing, with no debug-key fallback. Debug and profile builds use a `.dev` application id suffix. A release build refuses a non-https API URL, and the launcher name is "Car Rental".

**One SVG master for the brand mark.** The launcher icon, adaptive icon layers and splash glyphs are rendered from it. See [Development](DEVELOPMENT.md#brand-mark).
