# OpenExpense for Android

Native Android port of **OpenExpense**, built with **Kotlin**, **Jetpack Compose**, **Room**, and **DataStore** (Android 8.0 / API 26+).

- **Zero sign-up, zero cloud, zero tracking:** All user data stays locally on-device in Room + Preferences DataStore. The only network request is a read-only daily public exchange rate fetch (`open.er-api.com`) with zero user data sent and an offline fallback.
- **Pitch-black OLED Dark Mode (`#000000`) & Pure-White Light Mode (`#FFFFFF`)** + System mode.
- **Native Google Wallet & Bank Auto-Logging:** Uses Android's `NotificationListenerService` to capture Google Wallet / Google Pay and banking app notifications directly on-device—no Shortcuts required.

## Feature Parity with iOS

| Feature | iOS (`OpenExpense/`) | Android (`android/`) |
| --- | --- | --- |
| Local Database | SwiftData (7 models) | Room SQLite (7 entities + DAOs) |
| Preferences | `@AppStorage` / `UserDefaults` | Jetpack DataStore |
| UI & Navigation | SwiftUI paged `TabView` + floating dock | Jetpack Compose `HorizontalPager` + floating dock |
| Auto-Logging | Apple Pay Shortcuts (`AppIntents`) | `WalletNotificationListenerService` (Google Wallet + Bank notifications) |
| Multi-Currency | `open.er-api.com` + offline fallback | `open.er-api.com` + offline fallback |
| Recurring Bills | Auto-logged monthly + optional budget exclusion | Auto-logged monthly + optional budget exclusion |
| Import / Export | CSV import + CSV/JSON share | CSV import (SAF) + CSV/JSON share (`FileProvider`) |
| Onboarding | 5-step interactive coach-mark overlay | 5-step interactive coach-mark overlay |

## Build & Run

1. Install **Android Studio** (Ladybug / 2024.2+ with Android SDK 35 and JDK 17).
2. Open the `android/` directory in Android Studio (it will automatically sync Gradle using `gradle/libs.versions.toml`).
3. Select an Android emulator or physical device (API 26+) and press **Run**.

### Command Line (after JDK 17 + Android SDK are installed)

```bash
cd android
gradle assembleDebug
```

## Enabling Google Wallet & Bank Auto-Logging

1. Open **OpenExpense → Settings → Google Wallet Auto-Logging**.
2. Tap **Grant Notification Access** and enable **OpenExpense Auto-Logger** in Android's Notification Access settings.
   - *Android 13+ sideloaded APK note:* If **OpenExpense Auto-Logger** is grayed out ("Restricted setting"), open Android **Settings → Apps → OpenExpense → `⋮` (top right) → Allow restricted settings** once, then return to Notification Access.
3. Optionally add custom bank notification rules in **Settings → Bank Notification Parser** for any banking app.
4. Use the built-in **Test Auto-Log Simulator** to verify parsing without waiting for a real tap.

## Beta Distribution (GitHub Releases + Signed APK)

The workflow in `.github/workflows/android-release.yml` automatically builds and publishes a signed release APK whenever you push a version tag (e.g. `git tag v1.0.0-beta.1 && git push origin v1.0.0-beta.1`) or trigger it manually from the **Actions** tab.

### One-Time Keystore & GitHub Secrets Setup

1. Generate a private release keystore (keep it safe outside the repo—never commit `.jks` files):
   ```bash
   keytool -genkeypair -v \
     -keystore ~/openexpense-release.jks \
     -keyalg RSA -keysize 2048 -validity 10000 \
     -alias openexpense
   ```
2. Base64-encode it for GitHub Secrets:
   ```bash
   base64 -i ~/openexpense-release.jks | pbcopy
   ```
3. In your GitHub repo (**Settings → Secrets and variables → Actions**), add:
   - `ANDROID_KEYSTORE_BASE64` — pasted base64 string
   - `ANDROID_KEYSTORE_PASSWORD` — your keystore password
   - `ANDROID_KEY_ALIAS` — `openexpense`
   - `ANDROID_KEY_PASSWORD` — your key password

