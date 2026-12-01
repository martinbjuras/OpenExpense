# App Store Connect Metadata — OpenExpense

Copy-paste ready fields for App Store Connect.

---

## App Information

- **Name:** `OpenExpense`
- **Subtitle (max 30 chars — 29 used):** `Minimal Private Budget Tracker`
- **Primary Category:** `Finance`
- **Secondary Category:** `Productivity`
- **Age Rating:** `4+` *(Answer "None" to all content descriptions)*
- **Price:** `Free` (`$0.00`)
- **Copyright:** `© 2026 OpenExpense Contributors`

---

## Version Information (1.0)

### Promotional Text *(max 170 chars — 153 used; editable anytime without review)*
```
Zero sign-up, zero cloud tracking, 100% on-device. Track spending by card, log purchases automatically via Shortcuts, and manage recurring bills with ease.
```

### Description *(max 4000 chars)*
```
OpenExpense is a fast, minimal, open-source budget tracker built for people who want clarity without clutter, subscriptions, or accounts.

Everything stays 100% on your iPhone—no sign-up, no bank logins, no ads, and no tracking.

KEY FEATURES

• Glanceable Monthly Overview
See your monthly net balance, side-by-side income vs. spending breakdown, collapsible spend by card, and top spending categories in one clean view. Tap any card or category to jump straight to its transactions.

• Effortless 2-Second Logging
Add expenses or income in seconds with a custom one-thumb numpad, live category suggestions as you type, and instant swipe-down keyboard dismissal.

• Automatic Logging via Shortcuts
Connect OpenExpense to Apple Shortcuts' Transaction or Message automations to automatically log and categorize card taps and bank SMS alerts in the background—complete with quiet confirmation notifications and learned merchant rules.

• Classify Spending by Card
Create custom cards with purpose notes, custom accent colors, and optional default categories. Track exactly what each card covers and automatically match incoming card names.

• Separate Income Ledger
Keep paychecks, freelance work, and transfers organized in a dedicated Income tab—optionally linked to a card or tracked under a standalone account.

• Monthly Recurring Bills
Schedule rent, utilities, or subscriptions once and let OpenExpense log them automatically each month. Toggle "Exclude Recurring from Budget" to keep fixed bills visible in your totals while tracking discretionary spending against your monthly budget.

• Multi-Currency Travel Support
Log expenses, income, and recurring bills in 27+ currencies with automatic offline-first conversion to your home currency, while preserving the original foreign amount.

• Pitch-Black Dark Mode & Pure-White Light Mode
Designed for OLED displays in Dark Mode, crisp pure-white Light Mode, or automatic System appearance.

• Own Your Data
Import CSV statements and export your complete history anytime in CSV or JSON format.
```

### Keywords *(max 100 chars — 96 used; no spaces after commas)*
```
budget,expense,tracker,spending,money,finance,minimal,private,offline,income,cards,bills,receipt
```

### What's New in This Version *(for v1.0 / TestFlight)*
```
Initial release of OpenExpense — minimal, private, 100% on-device budget tracking with card classification, recurring bills, multi-currency conversion, and Shortcuts automation.
```

### URLs
- **Privacy Policy URL:** `https://github.com/<your-username>/OpenExpense/blob/main/PRIVACY.md` *(update with your public GitHub URL)*
- **Support URL:** `https://github.com/<your-username>/OpenExpense/issues`
- **Marketing URL (optional):** `https://github.com/<your-username>/OpenExpense`

---

## App Privacy (App Store Connect Questionnaire)

- **Do you or your third-party partners collect data from this app?** → **No, we do not collect data from this app.**
- *(Note: OpenExpense makes only a read-only, anonymous daily request to `open.er-api.com` for public currency exchange rates with zero user identifiers or financial data sent. `PrivacyInfo.xcprivacy` is already bundled in the app.)*

---

## App Review Information

- **Sign-In Required:** `No` *(uncheck "Sign-in required")*
- **Review Notes (paste into App Review Notes):**
```
OpenExpense is a 100% on-device, zero-sign-up budget tracker. No account or login is required.

How to test key features:
1. Tap the "+" button on Overview or Spending to log an expense using the custom numpad (you can also switch currencies via the currency pill in the top right).
2. Swipe horizontally or tap the bottom dock to navigate between Overview, Spending, Income, and Settings.
3. In Settings → Cards, add cards with custom colors; in Settings → Recurring Bills, add a monthly recurring bill.
4. In Settings → Apple Pay Auto-Logging, tap "Simulate Apple Pay Tap" to test automatic merchant categorization and local confirmation notifications.
5. OpenExpense also exposes two App Intents ("Log Card Transaction" and "Log Bank Notification or SMS") for optional user-configured automations in the Apple Shortcuts app.
```

---

## Screenshots Included

Two exact-resolution sets are included (App Store Connect automatically scales down to smaller iPhone sizes):

- **`AppStore/Screenshots/` (`1290 × 2796` px)** — For **iPhone 6.7" / 6.9" Display**
- **`AppStore/Screenshots-6.3/` (`1206 × 2622` px)** — For **iPhone 6.1" / 6.3" Display**

Both folders contain:
1. `01_Overview_Dark.png` — Pitch-black Overview with Net Balance, Income vs. Spending, Spend by Card & Categories
2. `02_Spending_Dark.png` — Fast Spending list with card & category filter pills, foreign currency amounts, and budget bar
3. `03_QuickAdd_Dark.png` — 2-second custom numpad with multi-currency live conversion & repeat monthly toggle
4. `04_Income_Dark.png` — Dedicated Income ledger with optional card linking & YTD tracking
5. `05_LightMode_Overview.png` — Pure-white Light Mode showcase + Dark/Light/System theme support

*(Note: App Store Connect's `5244 × 2950` / `3840 × 1646` Creative Assets banner is optional and only needed for custom product pages or App Store featuring.)*
