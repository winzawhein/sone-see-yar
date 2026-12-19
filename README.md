# Sone See Yar

Run `flutter pub get` and `flutter run` with the Flutter SDK bundled with Dart 3.13.2 or compatible. The default API is https://www.soneseeyar.com/api/v1/. To target a different environment, pass `--dart-define=API_BASE_URL=https://example.org/api/v1/`. Use HTTPS for authenticated traffic. Set `--dart-define=APP_VERSION=1.0.0` to match the release.

## Architecture

- `lib/app` restores the session and language before starting the router. Routes and menu entries share the destination registry. The theme defines colors and typography.
- `lib/core` holds configuration, Dio, the endpoint registry, the authentication interceptor, encrypted token storage, validation and failures. The API client uses a 15-second timeout. Private calls require a token. A 401 clears the matching session.
- `lib/shared` contains the response envelope, summary view data, reusable widgets and language preference. English and Myanmar UI strings use `lib/l10n`. API language follows the selected locale.
- `lib/features` contains 21 API modules plus marketplace, which combines categories and search. [API_FLOWS.md](API_FLOWS.md) maps every operation to its repository interface.
- Feature domain contracts use Dart types. Data repositories bind each method to a shared remote source. Riverpod providers compose implementations and controllers. Screens watch asynchronous state. Override repository providers in tests.
- Marketplace and login use typed models and use cases. Other operations accept maps for query/body fields and return a shared Payload with data and pagination metadata. Add typed DTOs and use cases as feature rules grow. File uploads take field names mapped to filename and bytes. Use indexed names such as images[0] for publishing. Preserve the same idempotency key when retrying the same order, proof or publish request.

## Marketplace data

Debug, profile and release builds use the same API. The carousel reads featured listings from GET /home and the grid reads GET /listings. Offline snapshots come from previous API responses. The five navigation positions are Home, Messages, Create listing, Alerts and Profile. Private operations require the existing sign-in flow.

## Available flows

Home supports paginated browsing, category filters, search, pull-to-refresh and seller conversations. Messages provides paginated inbox rows, unread counts, history, read receipts, text and image messages. Messages subscribes to private Reverb channels when the API enables them and an authenticated user is available. The foreground thread uses a 20-second REST fallback. The chat menu provides block controls, conversation hiding and sale confirmations.

The + action opens the authenticated listing form with category fields, township search, photo selection and streaming uploads. Repeating an unchanged request in the same form uses the same idempotency key. After upload the app checks processing every three seconds for up to one minute. The form stays editable after request errors. Keep the form open until the server returns a listing ID. Reopen Create listing to check the latest pending ID, replace failed photos or retry processing. No offline write queue is used.

The app retains inactive reads in Riverpod for three minutes. Home, the most recent filter result, categories, category fields and townships use local snapshots. Secure storage holds session-scoped first-page inbox and recent thread snapshots. Offline mode depends on a previous successful fetch. Private photo bytes are excluded from these snapshots. Public thumbnails use the image cache. Cached views revalidate on reconnect. Other feature modules are still mostly read-only summaries.

## Checks

Run `flutter analyze` and `flutter test` for offline checks. The contract test intercepts all 88 operations locally, including uploads and writes. Session tests use in-memory credentials. Run `flutter test tool/public_smoke_test.dart` separately for read-only live catalog verification. Test Keychain and Android secure storage on signed devices before release. Replace the starter application identifiers and configure provisioning for distribution.
