# OpenExpense

A pitch-black (and pure-white), minimal, open-source iOS budget tracker built with SwiftUI, SwiftData, and App Intents. Zero sign-up, zero cloud tracking, and automatic Apple Pay categorization.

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
- **Automatic Apple Pay Categorization & Card Matching** — Uses a native iOS App Intent (`LogApplePayIntent`) triggered by Apple Shortcuts' **Transaction** automation. Tap your card and OpenExpense matches both the **card** and **category** automatically (with optional per-card default categories as a fallback).
- **Separate Income Ledger** — Track paychecks, freelance work, or side-project payments in a dedicated **Income** tab with account labels (e.g. *Work Bank*) that never mix into your daily spending or card totals, with an optional collapsible *Net Overview*.
- **Custom Categories & Optional Monthly Budget** — Clean defaults (Food, Coffee, Groceries, Transport, Shopping, Bills, Entertainment, Health, Other) that you can customize, plus an optional monthly spending target with a live progress bar.
- **100% On-Device & Own Your Data** — Stored locally via SwiftData with auto-detected currency and one-tap **CSV** & **JSON** export.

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

OpenExpense includes an interactive setup guide (and tap simulator) inside **Settings → Apple Pay Auto-Logging**.

1. Open the Apple **Shortcuts** app on your iPhone → go to the **Automation** tab → tap **+**.
2. Choose **Transaction**.
3. Select the Apple Wallet card(s) you want to track, and choose **Run Immediately** so it logs silently in the background.
4. Tap **New Blank Automation**, search for **OpenExpense**, and add **Log Card Transaction**.
5. Map the fields:
   - **Amount** → tap → **Select Variable** → **Transaction** → tap **Transaction** → choose *Amount*
   - **Merchant** → repeat and choose *Merchant*
   - **Card** *(tap `>` to expand)* → repeat and choose *Card or Pass*
   - **Category** → leave empty so OpenExpense auto-categorizes it!

Whenever you tap Apple Pay, OpenExpense matches the merchant against your learned rules and built-in keywords, logs it instantly, and sends an optional quiet confirmation notification. If you ever recategorize a transaction in the app, toggle **"Remember for Apple Pay"** and it will categorize that merchant automatically forever.

---

## Project Structure

```
OpenExpense/
├── OpenExpenseApp.swift           # App entry point & SwiftData container
├── Models/
│   ├── Expense.swift              # Spending transaction model
│   ├── Category.swift             # Customizable categories
│   ├── IncomeEntry.swift          # Separate work & income ledger model
│   └── MerchantRule.swift         # Learned merchant → category rules
├── Services/
│   ├── Persistence.swift          # Shared ModelContainer & default seeding
│   ├── CategorizationEngine.swift # Merchant rule & keyword matching engine
│   ├── CurrencyFormatter.swift    # Locale-aware currency formatting
│   ├── DataExporter.swift         # CSV & JSON export
│   └── NotificationManager.swift  # Apple Pay logged notifications
├── Intents/
│   ├── LogApplePayIntent.swift    # AppIntent for Shortcuts Transaction trigger
│   └── OpenExpenseShortcuts.swift # AppShortcutsProvider
├── Theme/
│   ├── Theme.swift                # Pitch-black palette, springs, haptics
│   └── Components.swift           # MinimalCard, MonthSwitcher, MinimalNumpad
└── Views/
    ├── RootTabView.swift          # Floating dark dock + contextual "+" button
    ├── Spending/                  # SpendingView, AddExpenseSheet, ExpenseDetailSheet
    ├── Income/                    # IncomeView, AddIncomeSheet
    └── Settings/                  # SettingsView, ApplePaySetupView, CategoriesView, MerchantRulesView
```

## License

MIT — see [LICENSE](LICENSE).
