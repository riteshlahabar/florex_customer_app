# customer_florex_app — rules for working in this codebase

The Florex customer app (Flutter). It talks only to the Laravel API in
`../florexlaravel` (`/api/v1`); the API contract lives in
`../florexlaravel/docs/api/`. Read [ARCHITECTURE.md](ARCHITECTURE.md) for the full picture.

## Stack (decided — do not swap)

| Concern | Choice |
|---|---|
| State management | **Riverpod 3** (`flutter_riverpod`) only. No BLoC, GetX, Provider, setState for app state. |
| Pattern | **MVVM**: View (widget) → ViewModel (Notifier/AsyncNotifier) → Repository interface |
| HTTP | `dio`, wrapped behind `ApiClient` |
| Token storage | `flutter_secure_storage`, wrapped behind `SecureStore` |
| Payment window | `razorpay_flutter`, wrapped behind `PaymentGateway` |
| Tests | `flutter_test` + `mocktail` |
| JSON | Hand-written `fromJson` using `core/json/json_reader.dart`. No codegen (freezed/json_serializable) — fewer packages, strict parsing, no build_runner step. |

Do not add a package without asking. If one is unavoidable, stop and say which and why.

## Layers and folder layout

```
lib/
  main.dart                 ProviderScope + app shell only
  core/
    config/                 AppConfig (dart-define values, HTTPS check)
    di/                     core_providers.dart — the only place core objects are built
    error/                  Failure (sealed), ErrorCode, ErrorMapper
    json/                   JsonReader extension (typed field access)
    network/                ApiClient interface, DioApiClient, interceptors, refresh
    platform/               ExternalLinkOpener (opens the app store)
    presentation/           runMutation, PagedNotifier, retry policy
    storage/                SecureStore, SessionStore, CartTokenStore, IntroStore
    types/                  Money, ServerDate, AppVersion
  features/<feature>/
    domain/                 models + repository INTERFACES (pure Dart, no Dio, no Riverpod)
    data/                   *_repository_impl.dart — depends on ApiClient only
    presentation/           *_providers.dart (wiring) + *_view_model.dart
```

Features: app (bootstrap/version gate), auth, catalog, delivery, cart, wishlist,
addresses, orders, content, notifications. Code is grouped by feature first,
then by layer. A feature may import another feature's `domain/` or its
providers, never its `data/`.

## SOLID, concretely

- **S** — one class, one job: a repository talks to one area of the API; a
  view-model drives one screen; interceptors each do one thing.
- **O** — extend by adding, not editing: a new paged list subclasses
  `PagedNotifier` with one `fetchPage`; a new home section is a new
  `HomeSection` subtype.
- **L** — every implementation honours its interface's contract: methods
  return parsed models or throw a `Failure`, never a `DioException`.
- **I** — small interfaces: `CartRepository` and `CartMerger`,
  `AuthRepository` and `ProfileRepository`, `CheckoutRepository` and
  `OrderHistoryRepository`. One impl may implement several.
- **D** — view-models depend on repository interfaces; repositories depend on
  `ApiClient`/`SessionStore` interfaces; concrete classes are chosen only in
  `*_providers.dart` and `core/di/core_providers.dart`.

## Riverpod + MVVM conventions

- Providers are declared next to their view-model or in the feature's
  `*_providers.dart`. Interface-typed providers (`Provider<CartRepository>`)
  are what everything else reads; tests override those.
- `ref.watch` in `build`, `ref.read` in actions. Check `ref.mounted` after an
  `await` before setting state.
- Screen data: `AsyncNotifier`/`FutureProvider`. Per-item screens use
  `.family`; screens that should drop state on leave use `.autoDispose`.
- Actions that can fail without blanking the screen (cart, wishlist,
  addresses, coupon) return `Future<Failure?>` via `runMutation` and keep the
  last good state.
- Widgets never touch Dio, storage or repositories directly — only view-models.
- `ProviderScope(retry: retryOnlyNetworkFailures)` — only network failures are retried.

## Errors

- The API error envelope `{error:{code,message,errors}}` is mapped once, in
  `ErrorMapper`, to a sealed `Failure`: `NetworkFailure`, `UnauthenticatedFailure`,
  `ValidationFailure` (per-field messages, `firstErrorFor(field)`),
  `BusinessRuleFailure(code)`, `PriceChangedFailure(expected, actual)`,
  `NotFoundFailure`, `RateLimitedFailure`, `ServiceUnavailableFailure`, `UnexpectedFailure`.
- UI shows `failure.message`, and for forms highlights the first invalid field
  with its own message (global form rule).

## Money and dates

- Money is integer **paise** in the `Money` type, `{paise, display}` as the
  API sends it. Never `double` for money. Show `display`; compute with `paise`.
- Timezone is Asia/Kolkata. The API sends a display string (`dd-mm-yyyy`,
  `dd-mm-yyyy HH:mm`) plus `*_iso`; `ServerDate` keeps both. Show the display
  string; never format a device-local `DateTime` for the customer.
- Dates sent to the API are `dd-mm-yyyy` via `formatApiDate` from calendar fields.

## Security rules

- HTTPS only outside debug: `assertSecureBaseUrl` throws on a plain-http base URL in release.
- No secrets in code. Config comes from `--dart-define` (`FLOREX_API_BASE_URL`,
  `FLOREX_APP_VERSION`). Firebase config files (FCM only) are not committed.
- Tokens live only in `flutter_secure_storage` (Keychain / EncryptedSharedPreferences), never SharedPreferences or logs.
- Logging is debug-only and prints method, path and status — never headers,
  bodies, tokens, email addresses or sign-in codes.
- Path segments built from input are validated first (order number, slug, PIN) so nothing odd reaches a URL.
- A link from outside is untrusted: only `deepLinkLocation` reads it, https and the store's host only, path
  only. New website paths go into `routeForStorePath`; never one that leads to checkout or skips a guard.
- The guest cart token is accepted only if it is 40 alphanumeric characters, and is sent only on `/cart*`.
- On a 401 the token is refreshed once (single-flight) and the call replayed; a failed refresh clears the session and signs out.
- The client never decides prices or payment success: totals come from the
  server, placing sends the quoted total back (PRICE_CHANGED on mismatch), and
  an order is paid only when the server says so - never from what the gateway
  returned. Every order is prepaid online (`razorpay`, when the quote offers it;
  there is no cash on delivery), and none is placed that the app cannot take the
  payment for (`PaymentGateway.isReady`), except in the server's test mode.
  Success wording is only for a paid order. Statuses and payments are shown by
  the server's `*_label`, never the code. See ARCHITECTURE.md → Payment.
- **There is no sign-in bypass in the app.** FLOREX sends the one-time code on WhatsApp, so a
  developer machine exercises the real path: with `MAIL_MAILER=log` the backend writes
  the code to its own log. Nothing in the auth flow behaves differently in debug.
- The code length is read from the server (`code_length`), never hardcoded: it is an
  admin setting, and a fixed six would reject every code the day it changes.
- Certificate pinning is an option, not on yet: see ARCHITECTURE.md → Security.

## Limits and style

- Every file under **300 lines**; split by responsibility.
- No speculative code: no field, provider or class without a screen or API that needs it.
- `flutter analyze` must stay clean (no ignores without a comment saying why).

## Testing

- `flutter test` must pass before a commit.
- Core network code is tested through the real interceptor chain with
  `test/support/fake_adapter.dart` (no network).
- Repositories: mock `ApiClient` with mocktail; assert the request shape and the parsed model.
- View-models: `ProviderContainer.test(overrides: [...Provider.overrideWithValue(mock)])`.
- Each new repository or view-model gets at least its success path and its main failure path tested.
