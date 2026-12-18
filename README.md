# Sone See Yar

Run `flutter pub get` and `flutter run` with the Flutter SDK bundled with Dart 3.13.2 or compatible. The default API is https://www.soneseeyar.com/api/v1/. To target a different environment, pass `--dart-define=API_BASE_URL=https://example.org/api/v1/`. Use HTTPS for authenticated traffic. Set `--dart-define=APP_VERSION=1.0.0` to match the release.

## Architecture

- `lib/app` restores the session and language before starting the router. Routes and menu entries share the destination registry. The theme defines colors and typography.
- `lib/core` holds configuration, Dio, the endpoint registry, the authentication interceptor, encrypted token storage, validation and failures. The API client uses a 15-second timeout. Private calls require a token. A 401 clears the matching session.
- `lib/shared` contains the response envelope, summary view data, reusable widgets and language preference. English and Myanmar UI strings use `lib/l10n`. API language follows the selected locale.
- `lib/features` contains 21 API modules plus marketplace, which combines categories and search. [API_FLOWS.md](API_FLOWS.md) maps every operation to its repository interface.
- Feature domain contracts use Dart types. Data repositories bind each method to a shared remote source. Riverpod providers compose implementations and controllers. Screens watch asynchronous state. Override repository providers in tests.
- Marketplace and login use typed models and use cases. Other operations accept maps for query/body fields and return a shared Payload with data and pagination metadata. Add typed DTOs and use cases as feature rules grow. File uploads take field names mapped to filename and bytes. Use indexed names such as images[0] for publishing. Preserve the same idempotency key when retrying the same order, proof or publish request.

## Available flows

The marketplace loads the first page, filters by category slug, submits keyword searches and supports refresh and retry. The menu opens public and account overviews. Private destinations redirect to login and resume after successful sign-in. Seller and sale summaries require /sellers/:id or /sales/:id. Search appears directly on the marketplace. Sign-out clears the local session even when remote revocation fails.

The other pages are read-only summaries. Registration, password recovery, listing management, favorites changes, purchases, notification updates and chat actions have repository methods but still need interactive workflows. WebSocket delivery and push registration are not running. Some private response fields and translations still need verification on an authenticated device. GET featured-packages returned NOT_FOUND during public verification.

## Checks

Run `flutter analyze` and `flutter test` for offline checks. The contract test intercepts all 88 operations locally, including uploads and writes. Session tests use in-memory credentials. Run `flutter test tool/public_smoke_test.dart` separately for read-only live catalog verification. Test Keychain and Android secure storage on signed devices before release. Replace the starter application identifiers and configure provisioning for distribution.
