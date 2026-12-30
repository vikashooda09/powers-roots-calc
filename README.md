# Powers & Roots

A Flutter Android calculator for exact **squares (`n²`)**, **cubes (`n³`)**, **underroots (`√n`)**, and **undercubes (`∛n`)**.

## Download & Install on Android

1. Open [apk/powers-roots-v1.0.0.apk](apk/powers-roots-v1.0.0.apk) on your phone.
2. Tap **Download raw file** (or **View raw**).
3. Open the downloaded `.apk` and allow installation from your browser or file manager when prompted.

> **Note:** This release APK is signed with the default debug key for convenient sideloading. Configure a custom release keystore in `android/app/build.gradle.kts` before distributing on Google Play.

## Features

- **Powers & Roots Modes**: Instant switching between `n² / n³` and `√n / ∛n`.
- **Exact `BigInt` Decimal Math**: Eliminates floating-point drift (e.g., `0.1³ = 0.001`, `√2.25 = 1.5`, `∛1000 = 10`). Negative inputs produce real cube roots (`∛(−27) = −3`) and imaginary square roots (`√(−9) = 3i`). Non-perfect roots round to 10 decimal places.
- **On-Screen Keypad**: Tactile keypad with sign toggle (`±`), `−1`/`+1` steppers, quick mode swap (`⇄`), paste/copy support, and haptic feedback.
- **1D / 2D / 3D Geometry Strip**: Visualizes length, area, and volume (and inverse edges in Roots mode).
- **Reference Table & Batch Mode**: Quick `1–20`, `1–50`, and `1–100` presets plus custom `From` / `To` / `Step` ranges (up to 250 rows), search, column filters (`All`, `n²/n³`, `√/∛`), tap-to-load, and long-press to copy.
- **Persistent Offline History**: Stored locally via Android `SharedPreferences` (`MethodChannel`) with search, mode filtering, swipe-to-delete with Undo, copy, and clear all.
- **Light / Dark Theme Toggle**: Persisted Material 3 light and dark themes.

## Development

```bash
flutter analyze
flutter test
flutter build apk --release
```
