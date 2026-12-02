# AGENTS.md — OpenExpense

Guidance for coding agents working in this repository.

## Project Overview

**OpenExpense** is an open-source, 100% on-device budget tracker with two native apps in a single monorepo:
- **iOS (`OpenExpense/`):** Primary platform — built with **SwiftUI**, **SwiftData**, and **App Intents** (iOS 17.0+).
- **Android (`android/`):** Companion native port — built with **Kotlin**, **Jetpack Compose**, **Room**, and **DataStore** (API 26+).

### Core Principles
- **Zero sign-up, zero backend, zero tracking:** All user data stays locally on-device (`SwiftData` + `UserDefaults` on iOS; `Room` + `DataStore` on Android). The only network request is a read-only daily public exchange rate fetch (`open.er-api.com`) with zero user data sent and a built-in offline fallback.
- **Minimal & adaptive UI:** Supports both pitch-black OLED Dark Mode (`#000000`) and pure-white Light Mode (`#FFFFFF`), plus System mode. Keep screens uncluttered and fast.
- **Public open-source & store ready:** Never commit personal bank names, personal info, or personal signing details/keystores in placeholders or code. Keep `PrivacyInfo.xcprivacy` and `PRIVACY.md` accurate.
- **iOS-first, parity-tracked workflow:** Build and refine features on iOS (`OpenExpense/`) first, then mirror schema, domain rules, and UX updates to `android/` in batches or per milestone so both apps stay in sync.

---

## Build, Testing & Screenshots

The project uses Xcode's `PBXFileSystemSynchronizedRootGroup` (`objectVersion = 77`). Any `.swift` file or resource placed inside `OpenExpense/` is automatically included in the `OpenExpense` target without editing `project.pbxproj`.

### 1. Verify iOS Build
```bash
xcodebuild -project OpenExpense.xcodeproj \
  -scheme OpenExpense \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath /tmp/OpenExpenseDerivedData \
  CODE_SIGNING_ALLOWED=NO \
  build
```

### 2. Run Integrity Tests
Always run the integrity test suite after making changes. It verifies SwiftData schema registration, App Store / Siri `ITMS-90626` compliance, UI/theme guardrails, privacy manifest presence, screenshot integrity, and parsing/currency logic:

```bash
swift scripts/verify_integrity.swift
```

### 3. Regenerate Screenshots After UI Changes
Whenever you change the visual layout, colors, or key screens, update `scripts/generate_screenshots.swift` if needed and re-run it to refresh both the README / 6.9" (`1290 × 2796`) and 6.3" (`1206 × 2622`) App Store screenshots:

```bash
swift scripts/generate_screenshots.swift
```

### 4. Verify Android Build & Launch on Emulator
Whenever modifying `android/`, verify the debug APK compiles cleanly with JDK 17 and Gradle 8.11.1:

```bash
cd android
JAVA_HOME=/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home ./gradlew assembleDebug
```

To install and launch on the local `medium_phone` emulator via Android CLI:

```bash
android emulator start medium_phone
android run --device emulator-5554 --apks android/app/build/outputs/apk/debug/app-debug.apk
```

---

## Architecture

```
OpenExpense/
├── OpenExpenseApp.swift             # App entry point, ThemeManager injection, notification delegate
├── PrivacyInfo.xcprivacy            # Required App Store privacy manifest
├── Models/
│   ├── Expense.swift                # Spending transactions (optional Card, Category, isRecurring, foreign currency)
│   ├── Category.swift               # Customizable spending categories
│   ├── Card.swift                   # Payment cards/accounts (Apple Pay matching + default category)
│   ├── IncomeEntry.swift            # Income ledger (optionally linked to a Card)
│   ├── MerchantRule.swift           # Learned merchant keyword → category rules
│   ├── RecurringExpense.swift       # Monthly recurring bills auto-logged by RecurringService
│   └── BankParseRule.swift          # Custom SMS/notification parsing rules for non-Apple Pay banks
├── Services/
│   ├── Persistence.swift            # Shared SwiftData ModelContainer + default category seeding
│   ├── CategorizationEngine.swift   # Card matching, learned rules, built-in keywords, amount parsing
│   ├── ExchangeRateService.swift    # Offline-first multi-currency conversion + daily public rate cache
│   ├── RecurringService.swift       # Auto-logs due monthly bills + backfills isRecurring flags
│   ├── BankMessageParser.swift      # Custom regex + smart fallback parser for bank SMS/notifications
│   ├── ApplePayCardStore.swift      # Records discovered Apple Pay card names from Shortcuts
│   ├── CurrencyFormatter.swift      # Locale-aware currency formatting + symbol lookup
│   ├── DataExporter.swift           # CSV & JSON export
│   ├── CSVImporter.swift            # Wallet / bank CSV import
│   └── NotificationManager.swift    # Local notifications + foreground banner delegate
├── Intents/
│   ├── LogApplePayIntent.swift      # AppIntent for Shortcuts "Transaction" automation
│   ├── ParseBankMessageIntent.swift # AppIntent for Shortcuts "Message" automation
│   └── OpenExpenseShortcuts.swift   # AppShortcutsProvider
├── Theme/
│   ├── Theme.swift                  # ThemeManager (@Observable), adaptive Colors, springs, haptics, keyboard swipe helper
│   └── Components.swift             # MinimalCard, CategoryBadge, MonthSwitcher, MinimalNumpad, MinimalEmptyState
└── Views/
    ├── RootTabView.swift            # Paged TabView (swipeable) + floating dock + shared filter state
    ├── Overview/OverviewView.swift  # Net balance hero, compact collapsible Spend by Card, Spend by Category
    ├── Spending/                    # SpendingView, AddExpenseSheet, ExpenseDetailSheet
    ├── Income/                      # IncomeView, AddIncomeSheet, IncomeDetailSheet
    └── Settings/                    # SettingsView, ApplePaySetupView, CardsView, CategoriesView,
                                     # MerchantRulesView, RecurringExpensesView, BankParserView
```

---

## Conventions & Known Pitfalls

### SwiftData Migrations & iOS 17 Compatibility
- **Always provide inline default values** on any new non-optional stored property added to an existing `@Model` (e.g. `var isRecurring: Bool = false`) or make new properties optional (`Double?`, `String?`). Omitting inline defaults breaks automatic lightweight migration on existing devices (`CocoaError 134110`).
- **To-many `@Relationship` arrays:** Always declare them as non-optional with `= []` (e.g. `var expenses: [Expense] = []`). Optional `[Model]?` relationships crash SwiftData on iOS 17.0 (`initialValue = nil`).
- Every new `@Model` type must be registered in `Persistence.schema`.

### Theme & Styling
- **Never hardcode `Color.white` or `Color.black`** for adaptive UI elements. Use `Theme` semantic tokens (`Theme.background`, `Theme.surface`, `Theme.surfaceElevated`, `Theme.border`, `Theme.textPrimary`, `Theme.textSecondary`, `Theme.textTertiary`, `Theme.buttonPrimaryBg`, `Theme.buttonPrimaryFg`, `Theme.accentPositive`, `Theme.accentWarning`, `Theme.accentDanger`).
- **Toggles:** Always use `.tint(Theme.accentPositive)`. Never use `.tint(.white)` (the white thumb disappears on a white track).
- **Theme switching:** Managed by `@Observable ThemeManager`, which applies `window.overrideUserInterfaceStyle` directly. Do not replace it with `.preferredColorScheme(nil)` (which gets stuck when returning to System mode) or a native `UISegmentedControl` inside the paged `TabView`.

### Navigation & Gestures
- **Paged `TabView` swiping & jumps:** `RootTabView` uses `TabView(.page(indexDisplayMode: .never))` for native 1:1 interactive page swiping. In `switchTab(to:)`, adjacent taps (`abs(diff) == 1`) animate smoothly while multi-tab skips (e.g. Overview → Settings) assign `selectedTab` directly without `withAnimation` to avoid flashing intermediate pages. The floating dock animates its own pill via `.animation(Theme.springSnappy, value: selectedTab)`.
- **Keyboard dismissal:** Every screen with text input should dismiss the keyboard on downward swipe—use `.scrollDismissesKeyboard(.interactively)` on `ScrollView`s and `.dismissKeyboardOnSwipe()` on non-scrolling sheets.

### Domain Rules
- **Recurring bills vs. budget:** Recurring expenses (`isRecurring == true`) always remain visible in Overview totals, Spend by Card, Spend by Category, and Spending. When `excludeRecurringFromMonthly` is enabled, they are excluded **only** from the monthly budget bar/percentage (`budgetSpent`).
- **Multi-currency:** Foreign expenses store the converted home-currency approximation in `Expense.amount` (so all monthly totals and budgets stay in one currency) and preserve the original values in `originalAmount` and `originalCurrency`.
- **Apple Pay & Shortcuts (iOS):** Keep `LogApplePayIntent` silent (returning `.result()` without a dialog) and send confirmation via `NotificationManager` (or a failed-tap alert if amount is missing/offline). Record incoming card names via `ApplePayCardStore.record(...)` so users can import/link them in **Settings → Cards**.
- **Google Wallet & Bank Auto-Logging (Android):** Handled on-device via `WalletNotificationListenerService` (`NotificationListenerService`) using `BankMessageParser` and `CategorizationEngine`. Keep all 7 Room entities in `android/.../data/entities/` aligned with the 7 SwiftData `@Model` types; bump `OpenExpenseDatabase` version and add a `Migration` if modifying existing columns after release.
