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

Tests and future integrations (Firebase, FCM, Razorpay) swap a dependency by
overriding one provider.

## Integration seams (waiting on configuration)

| Seam | Interface | Current binding | Replace with |
|---|---|---|---|
| Phone OTP | `PhoneAuthProvider` | `UnconfiguredPhoneAuth` (or `LocalDevPhoneAuth` in debug with `FLOREX_LOCAL_OTP`) | Firebase Auth implementation |
| Push token | `PushTokenProvider` | `NoPushTokenProvider` | FCM implementation |
| Payment | `PaymentGateway` | `UnavailablePaymentGateway` | Razorpay implementation (backend `/payments` routes are not built yet) |

## Auth and session

1. OTP screen (`OtpViewModel`) → `PhoneAuthProvider` returns a Firebase ID token.
2. `SessionViewModel.signIn` → `POST /auth/firebase` → Sanctum token stored in secure storage.
3. `PostSignInTasks` (best effort): merge the guest cart, register the device for push.
4. On start, `SessionViewModel.build` restores the session and refreshes a token expiring within 3 days.
5. On a 401, `RefreshInterceptor` refreshes once for all concurrent calls; on failure it clears the session and `SessionExpirySignal` drops the app to guest.

## Cart

Guests get a cart token from the server (`X-Cart-Token`, 40 chars), stored in
secure storage and sent only on `/cart*`. After sign-in the guest cart is merged
and the token deleted. Every cart action returns the whole cart from the server.

## Checkout

`CheckoutViewModel`: editing → quoting → quoted → placing → awaitingPayment → done.
The quoted `expected_total_paise` is sent when placing; a 409 PRICE_CHANGED
triggers a re-quote, and the failure is kept so the customer confirms the new total.

## Configuration

```
flutter run --dart-define=FLOREX_API_BASE_URL=https://api.example.com/api/v1 --dart-define=FLOREX_APP_VERSION=1.0.0
```

Default base URL is `http://127.0.0.1:8000/api/v1` (debug only; release builds refuse http).
On the Android emulator use `http://10.0.2.2:8000/api/v1`.

## Security

- HTTPS enforced outside debug; tokens in secure storage; debug-only, sanitized logs.
- Input used in URL paths is validated before the request.
- **Certificate pinning (option):** when the production host is fixed, set
  `IOHttpClientAdapter.createHttpClient` in `dioProvider` to an `HttpClient`
  whose `badCertificateCallback` returns false and whose `SecurityContext`
  trusts only the pinned CA, or compare the leaf certificate's SHA-256 in
  `validateCertificate`. Keep a backup pin and a release plan for certificate
  rotation before turning it on.
- Release builds: build with `--obfuscate --split-debug-info=<dir>`.

## Tests

```
flutter test
flutter analyze
```

`test/core` — error mapping, value types, the full interceptor chain over a fake
adapter (bearer, cart token, single-flight refresh, failed refresh).
`test/features` — repositories against a mocked `ApiClient`, view-models with
provider overrides.
