# Florex customer app

Flutter app for Florex customers. Backend: `../florexlaravel` (`/api/v1`).

- Architecture: [ARCHITECTURE.md](ARCHITECTURE.md)
- Rules for contributors and AI assistants: [CLAUDE.md](CLAUDE.md)

## Run

```
flutter pub get
flutter run --dart-define=FLOREX_API_BASE_URL=http://10.0.2.2:8000/api/v1
```

Local OTP (debug only, backend must have `FIREBASE_LOCAL_FAKE=true` in its local env):
add `--dart-define=FLOREX_LOCAL_OTP=true` and use code `123456`.

## Check

```
flutter analyze
flutter test
```

UI screens are not built yet; the design will follow. `lib/` currently holds the
data, domain and view-model layers for every feature.
