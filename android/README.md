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
3. Optionally add custom bank notification rules in **Settings → Bank Notification Parser** for any banking app.
4. Use the built-in **Test Auto-Log Simulator** to verify parsing without waiting for a real tap.
