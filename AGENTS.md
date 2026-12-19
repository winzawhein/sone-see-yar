# Flutter Mobile Project Rules (`sone-see-yar/`)

These rules apply to all work inside this Flutter project. They mirror the root `AGENTS.md` and apply to every module DOR in `../dor/`.

## Hard rules

- **Never use `setState`.** Use Riverpod (`Notifier`, `AsyncNotifier`, `Provider`, `FutureProvider`, `StreamProvider`) for all application and UI state. `ConsumerWidget` is the default. `ConsumerStatefulWidget` is allowed only to own controller/animation lifecycles (`TextEditingController`, `ScrollController`, `FocusNode`, `AnimationController`); never call `setState` or keep mutable UI state in the `State` class.
- **Never commit changes.** Do not run `git add`, `git commit`, `git tag`, or `git push` unless the user explicitly asks for that exact action. Leave all edits in the working tree for the user to review.
- **API base URL:** `https://www.soneseeyar.com/api/v1` for production (normalize the join slash; the existing `Environment.baseUrl` default has a trailing slash). Local overrides go through `--dart-define=API_BASE_URL=...`. Never hard-code a different default.
- **Liquid glass UI:** Authentication, Profile, and Alerts must visibly implement the liquid-glass design in `../LiquidGlassAuth.html`: translucent glass surfaces, background blur, gradient rims, specular highlights, gradient CTAs, wave/auth background, floating glass bottom navigation. Do not replace these screens with flat Material cards.
- **No new dependencies without approval.** The DOR packages list packages still needing approval (currently Firebase Messaging and URL launcher) before adding them to `pubspec.yaml`. Packages already present in `pubspec.yaml` (`image_picker`, `uuid`, `lucide_icons_flutter`, `cached_network_image`, `connectivity_plus`, `crypto`) may be reused without new approval.
- **No demo-only behavior from the HTML prototype:** no fixed OTP `246810`, no "Fill sample details", no fake single-step registration, no "Reset preview complete" screen copy, no demo account. Real flows come from the API contracts in `../dor/`.
- **API docs and contracts:** the production API is `https://www.soneseeyar.com/api/v1`; local source-of-truth contracts are in `../dor/*/API.md`, generated from `routes/api/v1.php`, controllers, requests, resources, services, and tests.

## Working style

- Follow the existing feature structure: `lib/features/<feature>/{domain,data,application,presentation}` and shared code under `lib/shared`, `lib/core`, `lib/app`.
- Keep typed DTOs/models and use cases for auth/profile/alerts instead of passing raw maps into UI. Override repository providers with fakes in tests.
- Add or update tests for behavior changes. Run `flutter analyze` and the narrowest relevant `flutter test` files. Do not create throwaway verification scripts.
- Preserve existing user changes. Never revert or overwrite unrelated edits.
- Only create documentation files when explicitly requested; the DOR deliverables live in `../dor/`.

## Module ownership (mobile split)

The developer owning this workstream implements:

- **Authentication:** login, 3-step registration, 3-step password reset, session restore/expiry, logout, logout-all, device push registration, route guards.
- **Profile:** profile main (individual/business), profile settings, account security, devices, favorites, my listings tabs and actions, orders/featured, seller dashboard, shop settings, legal/about, theme/language.
- **Alerts:** notification inbox, unread badge, mark read/read-all, notification settings, push handling and deep links.

Other modules (Home/Discovery, listing detail/create/edit, Chat, Sale confirmation, public seller/shop) are owned by the other developer; integrate through the route contracts in `../dor/README.md`.
