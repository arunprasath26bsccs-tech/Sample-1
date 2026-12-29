# apk/

Release APKs are copied here after a build. Generated artifacts — do not edit by hand.

**Status 2026-12-21:** `CurioCam.apk` is not present. `flutter build apk --release` failed because
`flutter` is not installed/on `PATH`, and there is no app source or `pubspec.yaml` to build yet.
No placeholder APK has been created. See `../README.md`, `../APPLICATION_AUDIT.md`, and
`../PHYSICAL_DEVICE_TESTING.md` for actual results.

```powershell
cd ..\Source-Code
flutter build apk --release
Copy-Item ..\Source-Code\build\app\outputs\flutter-apk\app-release.apk .\<app_name>-1.0.0.apk
```

Install on a connected phone with `adb install -r <file>.apk`, or with
`flutter install` from `Source-Code/`.

Release builds currently use the Flutter debug signing config. Configure a production
keystore before publishing to a store.
