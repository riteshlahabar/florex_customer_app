# Florex customer app

Flutter app for Florex customers. Backend: `../florexlaravel` (`/api/v1`).

- Architecture: [ARCHITECTURE.md](ARCHITECTURE.md)
- Rules for contributors and AI assistants: [CLAUDE.md](CLAUDE.md)

## Run

```
flutter pub get
flutter run --dart-define=FLOREX_API_BASE_URL=http://10.0.2.2:8000/api/v1
```

Sign-in needs no extra flag and no third-party project: FLOREX emails the one-time code.
With the backend on `MAIL_MAILER=log` the code is written to its own
`storage/logs/laravel.log`, so the whole flow works against a local server with no real
inbox. Point the app at that server with the `FLOREX_API_BASE_URL` define above.

## Check

```
flutter analyze
flutter test
```

## Release build

```
.\tool\build_release.ps1 -ApiBaseUrl https://<host>/api/v1 -AppVersion 1.0.0
```

Always obfuscated, with symbols in `build/symbols`. Signing needs
`android/key.properties` (copy `android/key.properties.example`); see
ARCHITECTURE.md -> Android build.

## Screens

Every screen in `Florex Mobile App Design/` is built, wired to its view-model and the
API. Five of them are bottom-bar tabs (home, shop, wishlist, cart, account) inside a
`StatefulShellRoute`; everything else is pushed over them. The route table is
`lib/features/app/presentation/router/`.

Use `context.goTo(...)` from
`features/app/presentation/router/navigation.dart` to navigate - it switches branches
for a tab and pushes anything else. Pushing a tab route directly duplicates its page
key and trips an assertion in `Navigator`.

The look lives in `lib/core/theme/` (colours, type scale, dimensions, `ThemeData`) and
the shared widgets in `lib/core/presentation/widgets/`. DM Sans and Playfair Display are
bundled in `assets/fonts/`, so no font is fetched at runtime.

## Running against a LAN server

`android/app/src/debug/AndroidManifest.xml` allows cleartext HTTP in **debug only**, so a
device can reach an API server on the local network:

```
flutter run --dart-define=FLOREX_API_BASE_URL=http://<lan-ip>:<port>/api/v1
```

Release builds never get that permission, and `assertSecureBaseUrl` refuses a non-HTTPS
base URL outside debug.
