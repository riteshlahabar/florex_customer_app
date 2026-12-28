# Architecture — customer_florex_app

## Request flow

```
Widget ──watch──▶ ViewModel (Riverpod Notifier)
                     │ reads interface
                     ▼
              Repository (domain interface)
                     │ implemented by
                     ▼
              *RepositoryImpl (data) ──▶ ApiClient (interface)
                                              │ implemented by
                                              ▼
                                         DioApiClient
                                              │ Dio interceptor chain
       AppHeaders → Auth (bearer) → CartToken → Refresh(401) → SafeLog(debug)
                                              ▼
                                   Laravel /api/v1 (florexlaravel)
```

Every layer below the view-model either returns a parsed model or throws a
`Failure`. Transport exceptions never leave `DioApiClient`.

## Dependency wiring

All concrete classes are built in Riverpod providers:

- `core/di/core_providers.dart` — `appConfigProvider`, `secureStoreProvider`,
  `sessionStoreProvider`, `cartTokenStoreProvider`, `sessionExpiryProvider`,
  `tokenRefresherProvider`, `dioProvider`, `apiClientProvider`.
- `features/<f>/presentation/*_providers.dart` — one private provider builds
  the impl; public providers expose it typed as each interface it implements.

Tests and future integrations (FCM) swap a dependency by overriding one
provider.

## Integration seams (waiting on configuration)

| Seam | Interface | Current binding | Replace with |
|---|---|---|---|
| Push token | `PushTokenProvider` | `NoPushTokenProvider` | FCM implementation (needs `firebase_core` and `firebase_messaging`, waiting for the owner's approval) |

Push is otherwise ready: the token is registered after sign-in and removed at sign-out, and
`notificationTarget` (`router/notification_target.dart`) already turns a notification's action into a
page. An FCM tap handler only has to pass it `{type: action_type, order_number: action_order_number}`
from the message and open the answer with `goTo`. Ask for the notification permission when the customer
has a reason to say yes (after an order), never at the first start.

## Navigation

`features/app/presentation/router/` is the composition root for navigation; it
is the only place that knows every feature's screens.

Five tabs live in a `StatefulShellRoute` so each keeps its own stack. Every
other screen is pushed over them and wrapped in `NavScaffold`, which names the
tab it belongs under:

| Pushed screens | Tab kept lit |
|---|---|
| categories, search, offers, product detail | Shop |
| checkout address / schedule / payment, order placed | Cart |
| orders, order detail, profile, addresses, notifications, help, CMS page | Account |

So the bottom bar is on **every** screen, not just the five tabs, and it shows
where the customer is. `NavTab` (`widgets/nav_tabs.dart`) is the single source
of the tabs' icons, labels and routes; `AppNavBar` is the only thing that reads
`cartCountProvider`, so the badge is right on a pushed screen too. A new route
gets the bar by naming its tab in the router - screens stay unaware of it.

The auth screens (welcome, sign-in, sign-in help) are deliberately outside it:
there is no tab to go to before signing in.

Tapping a tab uses `go`, never `push`, so the bar leaves a pushed screen rather
than stacking another copy of the tab on top of it. `FlorexNavigation.goTo`
(`router/navigation.dart`) makes the same distinction for in-page links.

### Links from outside the app

A tapped `https://<store>/product/red-roses` opens the app on that product. Flutter hands the whole
address to go_router; `appRedirect` (`router/app_redirect.dart`) runs on every navigation:

1. `deepLinkLocation` accepts only `https` and the store's own host (`AppConfig.linkHost`, the API's
   host) and reads only the **path**; a query string or fragment is dropped, so a link can carry no
   token, code or onward page. Anything else opens Home.
2. `routeForStorePath` (`router/store_paths.dart`) is the one map from website paths to routes, used by
   admin-authored links and policy links too. It never answers a checkout page.
3. `accessRedirect` then guards the page as always: an order asks a guest to sign in and comes back, and
   the server answers "not found" for another customer's order.

While the saved session is still being read, a page that needs one waits on the splash screen (`/`).

Android claims `/shop`, `/categories`, `/offers`, `/product/`, `/category/` and `/account/orders` in its
manifest; iOS reads the same list from the website (`Content\Support\AppLinks`). Never claim staff,
checkout, payment or account-deletion pages: they belong in the browser. Links open the app only after
the website serves the two `/.well-known` files, which need the signing fingerprint and Apple team id in
the backend `.env` (`APP_LINK_ANDROID_SHA256`, `APP_LINK_APPLE_TEAM_ID`).

If the website moves to another host, change all three: `FLOREX_API_BASE_URL`, `florexLinkHost` in
`android/gradle.properties`, `FLOREX_LINK_HOST` in `ios/Flutter/App.xcconfig`.

### Before the app: update and introduction

`StartGate` (above the router, so a link is still followed afterwards) shows, in this order:

- `UpdateRequiredScreen` when the build is older than `versions.<platform>.minimum`. There is no way past it.
- the introduction, once per phone. Words, pictures and the on/off switch are the admin's **Mobile app**
  settings (`app.intro_*`). No connection within four seconds: the app opens and tries again next start.

A build older than `latest` gets `UpdateBanner` on Home instead, until "Later". The update button opens
the store address from the server, only if it is a Google Play or App Store page, through
`ExternalLinkOpener` - a small channel in `MainActivity.kt` and `AppDelegate.swift`, so no package.

## Auth and session

1. `SignInScreen` → `OtpViewModel.submitDetails(phone, signUp:)` → `POST /auth/otp/send`.
   FLOREX sends a one-time code on WhatsApp; the response carries the resend cooldown, the
   code's lifetime and its length (an admin setting, so it is read and not assumed). A
   sign-up also asks name, email, customer type and, for a business, its name and GSTIN.
2. The same screen's second step → `OtpViewModel.verify(code)` →
   `SessionViewModel.signIn` → `POST /auth/otp/verify` → Sanctum token in secure storage.
   The number is held in the view-model between the steps and is never an editable field
   on the code step: a code only proves ownership of the number it was sent to.
3. A login with no account (`ACCOUNT_NOT_FOUND`), or a sign-up detail the server refuses
   (`EMAIL_IN_USE`), goes back to the details. The code is still live, so it is sent again
   with them instead of asking for another.
4. On start, `SessionViewModel.build` restores the session and refreshes a token expiring within 3 days.
5. On a 401, `RefreshInterceptor` refreshes once for all concurrent calls; on a failed refresh, or a 401 on the replayed call, it clears the session and `SessionExpirySignal` drops the app to guest.
6. Customer data follows the session: every customer-scoped view-model (addresses, orders, current orders, wishlist, notifications, profile, profile photo) watches `sessionKeyProvider` (the signed-in user id) in `build`, so sign-out, expiry or another account signing in drops the previous customer's data.

### Deleting the account

Both stores require it inside the app. Profile > `DeleteAccountScreen` (`/account/delete`, needs a session):
what goes and what stays (`DeletionSummary`, the same lists as the website's `/delete-account`), then
`AccountDeletionViewModel`: `POST /me/deletion/code` sends a WhatsApp code to the account's own number, and
`POST /me/deletion` with the code deletes it. The app never sends a number or an account id. An open order or
refund is refused with `ACCOUNT_HAS_OPEN_ORDERS`, and the screen offers the orders. On success
`AccountDeletionRepositoryImpl` clears the token and `SessionViewModel.accountDeleted` drops the app to guest,
without `/auth/logout`: the server has already ended every session.

## Approval and prices

FLOREX approves a customer before they see prices or buy. `PriceAccess`
(`priceAccessProvider`) is the app's one definition; the server is what enforces it.

- A guest's cart and buy buttons lead to sign-in; a customer not approved is led to
  `ApprovalStatusScreen` (`/account/approval`). `accessRedirect` keeps both out of checkout.
- Every provider whose answer carries prices awaits `ref.watchPriceScope()`, so it loads
  again on sign-in, sign-out, approval or suspension. Widgets show a price only while
  `access.isOpen`, whatever the data holds.
- The status is asked again when the app comes back to the screen (`SessionRefresher`), on
  pull to refresh, and when any call answers `APPROVAL_REQUIRED` (`ApprovalInterceptor`),
  which also opens the status screen.
- The price filter (`PriceRangeFields`, whole rupees on screen, paise in `ProductQuery`) is drawn and applied only
  while prices are open; `ShopFilters` drops a price range and a price sort when they close.
- The profile form asks for the business details only while the status is `info_requested`.

## Cart

Only an approved customer has a cart. A guest cart built by an older app version
(`X-Cart-Token` in secure storage) is sent once, to `POST /cart/merge`, and the token
deleted. Every cart action returns the whole cart from the server.

## Checkout

`CheckoutViewModel`: editing → quoting → quoted → placing → awaitingPayment → done.
Every order is prepaid online. Checkout uses `razorpay` from the quote's
`payment_methods` and ignores anything else listed. Without it, or when the quote is
not in test mode and `PaymentGateway.isReady` is false, the customer is told online
payment is not available and the order button is off: an order the app cannot take
the payment for is never placed.
The order button takes a fresh quote and places at once. If that total is not the one
on screen, or the server answers 409 PRICE_CHANGED, nothing is placed and the customer
confirms the new total first.

## Payment

The server decides everything: the app opens the gateway and then asks.
`OrderPaymentViewModel` (one per order number) runs it for checkout and for Pay now on
the order placed and order details screens (`OrderPaymentPanel`). It is not
auto-disposed, so an order being checked is not offered Pay now again on another screen.

1. `POST /orders` and `POST /orders/{number}/pay` return the order with `payment`
   (`Order.paymentRequest`).
2. `required` false: the server's test mode (`RAZORPAY_BYPASS`), or already paid. The
   gateway is skipped and the order is read back from the server. Checkout says that no
   money is taken when the quote has `payment_test_mode`.
3. `required` true: `PaymentGateway.pay` opens the window with `PaymentCheckout`, limited to
   the time left until `expires_at`. If the server sent no Razorpay order, Pay now stays.
   `RazorpayPaymentGateway` is the only class that knows the `razorpay_flutter` plugin.
4. `PaymentReceipt` goes to `POST /payments/verify`. `PaymentCancelled`, `PaymentFailed`
   (an external wallet included) or a gateway that throws: `GET /payments/{number}` says
   whether it is unpaid.
5. `PAYMENT_PENDING` or a lost connection after paying: phase `checking`. The status is
   asked again on `checkDelays` (about seven minutes) and by "Check again"; Pay now is
   not offered. A receipt the server has not answered yet is sent again.
6. `ORDER_ALREADY_PAID`, `ORDER_EXPIRED`, `ORDER_CANCELLED`, `ORDER_NOT_PAYABLE`: Pay now
   goes and the order is reloaded.

The key id comes from the server with every payment; the app holds none. Native setup:
Android needs none (the SDK brings its R8 rules and UPI app queries), iOS lists the UPI
apps in `Info.plist` (`LSApplicationQueriesSchemes`).

The checking state lives in memory. After an app restart Pay now is offered again; the
server looks for an earlier payment before it opens a new one.

## Configuration

```
flutter run --dart-define=FLOREX_API_BASE_URL=https://api.example.com/api/v1 --dart-define=FLOREX_APP_VERSION=1.0.0
```

Default base URL is `http://127.0.0.1:8000/api/v1` (debug only; release builds refuse http).
On the Android emulator use `http://10.0.2.2:8000/api/v1`.

## Android build

Release builds go through the script, which always passes
`--obfuscate --split-debug-info=build/symbols` plus both dart-defines, and
refuses a non-HTTPS API URL:

```
.\tool\build_release.ps1 -ApiBaseUrl https://<host>/api/v1 -AppVersion 1.0.0 [-Target apk|appbundle|ipa]
tool/build_release.sh https://<host>/api/v1 1.0.0 [apk|appbundle|ipa]
```

Keep `build/symbols` for every shipped version (outside git): it turns an
obfuscated crash stack trace back into readable code
(`flutter symbolize -i <trace> -d build/symbols/app.android-arm64.symbols`).

### Release signing

`android/app/build.gradle.kts` signs release builds with the key described in
`android/key.properties`. That file and every `*.jks` / `*.keystore` are
gitignored; never commit them.

1. Create the upload key once, outside the repo, and keep it and its
   passwords in the team's password manager - losing it means the Play
   listing can no longer be updated:
   `keytool -genkey -v -keystore florex-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias florex-upload`
2. Copy `android/key.properties.example` to `android/key.properties` and fill
   in `storeFile` (relative to `android/app/`, or absolute), `storePassword`,
   `keyAlias` and `keyPassword`.
3. Build with the script above, then check the signer:
   `apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk`.

Without `android/key.properties` a release build stops and says why. It never falls back to the debug key.

Give the script a higher build number for every store upload: `-BuildNumber 2`, or `BUILD_NUMBER=2` before the
`.sh`. Without it the one in `pubspec.yaml` is used.

### iOS signing

`ios/Flutter/App.xcconfig` is included by the debug and release settings. It names the entitlements
(`Runner/Runner.entitlements`: associated domains; push is added with the Firebase packages) and the link host, and reads the optional
`ios/Flutter/Signing.xcconfig` (gitignored). On the Mac, copy `Signing.xcconfig.example` to it and put in the
Apple team id. In the Apple account, switch on Push Notifications and Associated Domains for
`com.florex.customer`. No iOS build has been made yet: it needs a Mac.

### Store forms

- Account deletion link for Google Play: `https://<store>/delete-account`.
- App Store asks about export compliance (encryption) on upload; the owner answers it.

The main manifest sets `android:allowBackup="false"` and
`android:fullBackupContent="false"`, so the session token in secure storage is
never copied into a cloud or adb backup and restored on another device.

Verified on a device (Galaxy J6+, Android 10) against a local API over
`adb reverse tcp:8000 tcp:8000`, which lets the phone use the default
`http://127.0.0.1:8000/api/v1` and needs no firewall rule or LAN address.

Two manifest facts worth keeping straight:

- `INTERNET` is declared in **`src/main/AndroidManifest.xml`**. The debug and
  profile manifests also declare it, but those merge only into their own
  variants - a release build without the main one ships with no network access
  and every API call fails. `aapt2 dump permissions <apk>` is the check.
- `usesCleartextTraffic` stays in the **debug** manifest only, so a developer
  phone can reach an http API while a release build cannot. `AppConfig`'s
  `assertSecureBaseUrl` refuses a non-HTTPS base URL outside debug as well.

The app id is **`com.florex.customer`** on both platforms: Android
`namespace`/`applicationId` plus the Kotlin package, and the iOS
`PRODUCT_BUNDLE_IDENTIFIER` (tests are `com.florex.customer.RunnerTests`). It is
the app's identity for signing, Firebase registration and the installed-app
upgrade path, so it must not change again after the first signed build - and a
Firebase `google-services.json` has to be registered against this id, not the
`com.example` one Flutter generated.

## Security

- HTTPS enforced outside debug; tokens in secure storage; debug-only, sanitized logs.
- Input used in URL paths is validated before the request.
- **Certificate pinning (option):** when the production host is fixed, set
  `IOHttpClientAdapter.createHttpClient` in `dioProvider` to an `HttpClient`
  whose `badCertificateCallback` returns false and whose `SecurityContext`
  trusts only the pinned CA, or compare the leaf certificate's SHA-256 in
  `validateCertificate`. Keep a backup pin and a release plan for certificate
  rotation before turning it on.
- Release builds: `tool/build_release.ps1` or `.sh` (always obfuscated, symbols in `build/symbols`); release signing from the gitignored `android/key.properties`; app backups off. See Android build.

## Tests

```
flutter test
flutter analyze
```

`test/core` — error mapping, value types, the full interceptor chain over a fake
adapter (bearer, old cart token, approval refusal, single-flight refresh, failed refresh).
`test/features` — repositories against a mocked `ApiClient`, view-models with
provider overrides.
`test/features/app` — the bottom bar: `nav_scaffold_test.dart` covers the
wrapper, and `router_bottom_nav_test.dart` walks the **real** route table from
`appRouterProvider`, so a screen added later without naming its tab fails there
rather than shipping with no bar.

Two things that test file has to work around, both deliberate app behaviour:

- `ProviderContainer` is built with `retry: retryOnlyNetworkFailures`, as
  `main.dart` does. Without it Riverpod retries a parse failure on a timer that
  outlives the test.
- `productDetailProvider` keeps its slug alive for two minutes with a
  `Future.delayed` that `ignore()` does not cancel, so each test pumps past it
  before finishing.
