# OpenExpense

A pitch-black (and pure-white), minimal, open-source budget tracker for **iOS** (SwiftUI, SwiftData, App Intents) and **Android** (Kotlin, Jetpack Compose, Room). Zero sign-up, zero cloud tracking, and automatic Apple Pay / Google Wallet categorization.

<p align="center">
  <img src="AppStore/Screenshots/01_Overview_Dark.png" alt="Overview (Dark)" width="18%" />
  <img src="AppStore/Screenshots/02_Spending_Dark.png" alt="Spending" width="18%" />
  <img src="AppStore/Screenshots/03_QuickAdd_Dark.png" alt="Quick Add Expense" width="18%" />
  <img src="AppStore/Screenshots/04_Income_Dark.png" alt="Income" width="18%" />
  <img src="AppStore/Screenshots/05_LightMode_Overview.png" alt="Overview (Light)" width="18%" />
</p>

## Features

- **Overview Tab & Per-Card Spending** — See your entire month at a glance: total spending, a breakdown by card (e.g. main savings card, rent/bills card, groceries card) with tap-to-expand category details, top categories, and your separate income summary.
- **Fast, Minimal Spending Tracker** — Pure `#000000` OLED black UI, smooth spring animations, haptic feedback, card & category filtering, and a one-thumb custom numpad so logging an expense takes 2 seconds.
- **Automatic Tap-to-Pay & Bank Logging** — On **iOS**, uses a native App Intent (`LogApplePayIntent`) triggered by Apple Shortcuts' **Transaction** automation. On **Android**, uses a native `NotificationListenerService` (`WalletNotificationListenerService`) to automatically capture Google Wallet / Google Pay and banking app notifications directly on-device.
- **Separate Income Ledger** — Track paychecks, freelance work, or side-project payments in a dedicated **Income** tab with account labels (e.g. *Work Bank*) that never mix into your daily spending or card totals, with an optional collapsible *Net Overview*.
- **Custom Categories, Multi-Currency & Monthly Budget** — Clean defaults (Food, Coffee, Groceries, Transport, Shopping, Bills, Entertainment, Health, Other), offline-first daily FX conversion (`open.er-api.com`), monthly recurring bills, and an optional monthly spending target with a live progress bar.
- **100% On-Device & Own Your Data** — Stored locally via SwiftData (iOS) or Room (Android) with one-tap **CSV** & **JSON** export and CSV import.

---

## Install on Your iPhone (Free, 2 Minutes)

No paid Apple Developer account required — a regular free Apple ID works.

1. Open `OpenExpense.xcodeproj` in **Xcode** on your Mac.
2. Select the **OpenExpense** project in the left sidebar → **Signing & Capabilities**.
3. Under **Team**, pick your personal Apple ID (if not listed, add it in *Xcode → Settings → Accounts*).
4. Change the **Bundle Identifier** from `com.openexpense.app` to something unique (e.g. `com.yourname.openexpense`).
5. Plug your iPhone into your Mac, select your iPhone in the top Xcode device picker, and press **Cmd + R** (Run).
6. On your iPhone, if prompted with *Untrusted Developer*, go to **Settings → General → VPN & Device Management** and trust your Apple ID.

> **About the 7-day signing window:** Free Apple ID signatures expire after 7 days by Apple policy. You have three ways to handle it:
> 1. **Xcode Wireless Refresh (Free):** Enable *Connect via network* in Xcode once, and refreshing takes one Cmd + R without a cable.
> 2. **SideStore / AltStore (Free, Auto-Refresh):** Export an unsigned IPA and let SideStore/AltStore auto-refresh it in the background every few days over Wi-Fi.
> 3. **Apple Developer Program (\$99/yr):** Removes the 7-day limit (1-year Xcode signing, 90-day TestFlight, or App Store distribution).

---

## Set Up Automatic Apple Pay Logging

OpenExpense includes an interactive setup checklist, iOS-version-specific guide, and tap simulator inside **Settings → Apple Pay Auto-Logging**.

### Before You Start
- **Keep Apple Wallet Notifications ON:** Enable notifications in iOS **Settings → Notifications → Wallet** and on each card (**Wallet → Card → `⋯` → Card Details → Notifications**). Without Wallet notifications, iOS won't fire the automation.
- **In-Person NFC Taps Only:** Apple's Shortcuts **Transaction** trigger only fires for physical terminal / transit taps (not online Safari or in-app Apple Pay checkouts—use OpenExpense's **Bank SMS Parser** or `+` for those).

### Automation Steps
1. Open the Apple **Shortcuts** app on your iPhone → go to the **Automation** tab → tap **+**.
2. Choose **Transaction**.
3. Select the Apple Wallet card(s) you want to track, choose **Run Immediately**, and turn off *Notify When Run* if you only want OpenExpense's alert.
4. Tap **Next**, then tap **Create New Shortcut** (or **New Blank Automation**) first → tap **Add Action** → search for **OpenExpense** → pick **Log Card Transaction**.
5. Link the fields based on your iOS version *(leaving Amount or Merchant unlinked will cause Shortcuts to pop up asking you to type them)*:
   - **iOS 17–26 (`Shortcut Input`):**
     - **Amount** → tap **Shortcut Input** above the keyboard (or *Select Variable → Shortcut Input*) → tap the blue `Shortcut Input` pill → choose *Amount*
     - **Merchant** → repeat and choose *Merchant* (or *Name*)
     - **Card** *(tap `>` to expand)* → repeat and choose *Card or Pass*
   - **iOS 27+ (`Transaction`):**
     - **Amount** → tap → **Select Variable** → **Transaction** → tap **Transaction** → choose *Amount*
     - **Merchant** → repeat and choose *Merchant*
     - **Card** *(tap `>` to expand)* → repeat and choose *Card or Pass*
   - **Category** → leave empty so OpenExpense auto-categorizes it!
6. Tap **Done** *(do not press the Play ▶ button during setup—there is no live tap yet)*.

Whenever you tap Apple Pay, OpenExpense matches the merchant against your learned rules and built-in keywords, logs it instantly, and sends an optional quiet confirmation notification. If you ever recategorize a transaction in the app, toggle **"Remember for Apple Pay"** and it will categorize that merchant automatically forever.

---

## Install on Android (API 26+)

See [android/README.md](android/README.md) for full details.

1. Open the `android/` folder in **Android Studio** (or build via CLI with JDK 17 + Android SDK 35):
   ```bash
   cd android
   ./gradlew assembleDebug
   ```
2. Install the generated APK (`android/app/build/outputs/apk/debug/app-debug.apk`) on your Android phone or emulator.
3. For automatic Google Wallet & bank notification logging, open **Settings → Google Wallet Auto-Logging** and grant Notification Access to **OpenExpense Auto-Logger**.

---

## Project Structure

```
OpenExpense/                       # iOS app (SwiftUI + SwiftData + App Intents)
├── OpenExpenseApp.swift           # App entry point & SwiftData container
├── Models/                        # Expense, Category, Card, IncomeEntry, MerchantRule, RecurringExpense, BankParseRule
├── Services/                      # Persistence, CategorizationEngine, ExchangeRateService, RecurringService, BankMessageParser, CSV/JSON
├── Intents/                       # LogApplePayIntent, ParseBankMessageIntent
├── Theme/                         # Theme.swift, Components.swift
└── Views/                         # RootTabView, OnboardingView, Overview, Spending, Income, Settings

android/                           # Android app (Kotlin + Jetpack Compose + Room + DataStore)
├── gradlew                        # Gradle 8.11.1 wrapper
├── gradle/libs.versions.toml      # Version catalog
└── app/src/main/java/com/openexpense/app/
    ├── data/                      # Room entities, DAO, OpenExpenseDatabase, PreferencesManager
    ├── service/                   # CategorizationEngine, ExchangeRateService, RecurringService, BankMessageParser, WalletNotificationListenerService
    ├── viewmodel/                 # OpenExpenseViewModel
    └── ui/                        # RootScreen, OnboardingOverlay, theme, components, overview, spending, income, settings
```

## License

MIT — see [LICENSE](LICENSE).
