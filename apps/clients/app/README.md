# app

The Fitadel app for Android (8 and later) and the web, built with Flutter
([ADR-0015](../../../docs/adr/0015-flutter-for-android-and-web.md)). Its look comes from
[design-system](../../../libs/clients/design-system/README.md), and its icon from
[design-tokens](../../../libs/shared/design-tokens/README.md#changing-the-logo).

```bash
cd apps/clients/app
flutter run -d chrome   # in the browser
flutter run             # on the phone connected over USB
```

Press `r` in the terminal to reload after a change. For a phone, see
[platforms.md](../../../docs/development/platforms.md).

| Target                      | What it does                                    |
| --------------------------- | ----------------------------------------------- |
| `pnpm nx test app`          | the tests                                       |
| `pnpm nx build-web app`     | the web version, in `build/web`                 |
| `pnpm nx build-android app` | a debug APK, in `build/app/outputs/flutter-apk` |
