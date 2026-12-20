import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(ThemeManager.self) private var themeManager
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]
    @Query(sort: \IncomeEntry.date, order: .reverse) private var income: [IncomeEntry]
    @Query private var rules: [MerchantRule]
    @Query(sort: \Category.sortOrder) private var categories: [Category]
    @Query(sort: \Card.sortOrder) private var cards: [Card]
    @Query private var recurringItems: [RecurringExpense]
    @Query private var bankRules: [BankParseRule]

    @AppStorage("monthlyBudgetEnabled") private var budgetEnabled = false
    @AppStorage("monthlyBudgetAmount") private var budgetAmount: Double = 1500
    @AppStorage("excludeRecurringFromMonthly") private var excludeRecurring = false
    @AppStorage(CurrencyFormatter.currencyKey) private var currencyCode = ""
    @AppStorage(NotificationManager.applePayNotificationsKey) private var applePayNotifications = true

    var onReplayTutorial: (() -> Void)? = nil

    private struct PendingCurrencyChange {
        let rawSelection: String
        let oldCode: String
        let newCode: String
    }

    @State private var budgetInput = ""
    @State private var showResetConfirmation = false
    @State private var pendingCurrencyChange: PendingCurrencyChange?
    @State private var showCSVImporter = false
    @State private var importMessage: String?
    @State private var csvURL: URL?
    @State private var jsonURL: URL?

    private var currencyPickerSelection: Binding<String> {
        Binding(
            get: { currencyCode },
            set: { handleCurrencySelectionChange(to: $0) }
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Settings")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)

                    // Apple Pay Hero Card
                    NavigationLink {
                        ApplePaySetupView()
                    } label: {
                        MinimalCard(padding: 18, cornerRadius: 22) {
                            HStack(spacing: 14) {
                                CategoryBadge(icon: "wave.3.right", color: Theme.textPrimary, size: 44)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Apple Pay Auto-Logging")
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundStyle(Theme.textPrimary)
                                    Text("Auto-categorize every card tap via Shortcuts")
                                        .font(.system(size: 13))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Theme.textTertiary)
                            }
                        }
                    }
                    .buttonStyle(PressableButtonStyle())

                    // Budget Section
                    sectionHeader("BUDGET")
                    MinimalCard(padding: 16, cornerRadius: 20) {
                        VStack(spacing: 14) {
                            Toggle(isOn: $budgetEnabled.animation(Theme.springSnappy)) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Monthly Spending Target")
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(Theme.textPrimary)
                                    Text("Shows a progress bar on Overview & Spending")
                                        .font(.system(size: 12))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                            }
                            .tint(Theme.accentPositive)

                            if budgetEnabled {
                                Divider().background(Theme.borderSubtle)
                                HStack {
                                    Text("Monthly Limit (\(CurrencyFormatter.currentSymbol))")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundStyle(Theme.textSecondary)
                                    Spacer()
                                    TextField("1500", text: $budgetInput)
                                        .keyboardType(.decimalPad)
                                        .multilineTextAlignment(.trailing)
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                        .foregroundStyle(Theme.textPrimary)
                                        .frame(width: 110)
                                        .onChange(of: budgetInput) { _, newValue in
                                            if let val = Double(newValue), val >= 0 {
                                                budgetAmount = val
                                            }
                                        }
                                }
                            }

                            Divider().background(Theme.borderSubtle)

                            Toggle(isOn: $excludeRecurring.animation(Theme.springSnappy)) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Exclude Recurring from Budget")
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(Theme.textPrimary)
                                    Text("Still shown in Spending, excluded from budget %")
                                        .font(.system(size: 12))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                            }
                            .tint(Theme.accentPositive)
                        }
                    }

                    // Organization Section
                    sectionHeader("CUSTOMIZATION")
                    MinimalCard(padding: 0, cornerRadius: 20) {
                        VStack(spacing: 0) {
                            HStack(spacing: 12) {
                                Image(systemName: "circle.lefthalf.filled")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(Theme.textSecondary)
                                    .frame(width: 24)
                                Text("Theme")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(Theme.textPrimary)
                                Spacer(minLength: 8)
                                HStack(spacing: 4) {
                                    ForEach(AppAppearance.allCases) { mode in
                                        let isSelected = themeManager.appearance == mode
                                        Button {
                                            guard themeManager.appearance != mode else { return }
                                            Haptics.selection()
                                            withAnimation(Theme.springSnappy) {
                                                themeManager.appearance = mode
                                            }
                                        } label: {
                                            Text(mode.title)
                                                .font(.system(size: 12, weight: .semibold))
                                                .foregroundStyle(isSelected ? Theme.buttonPrimaryFg : Theme.textSecondary)
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 6)
                                                .background(
                                                    Capsule()
                                                        .fill(isSelected ? Theme.buttonPrimaryBg : Color.clear)
                                                )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(3)
                                .background(Theme.surfaceElevated, in: Capsule())
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)

                            Divider().background(Theme.borderSubtle).padding(.leading, 54)

                            NavigationLink {
                                CardsView()
                            } label: {
                                settingsRow(
                                    icon: "creditcard",
                                    title: "Cards",
                                    detail: "\(cards.count)"
                                )
                            }

                            Divider().background(Theme.borderSubtle).padding(.leading, 54)

                            NavigationLink {
                                RecurringExpensesView()
                            } label: {
                                settingsRow(
                                    icon: "arrow.triangle.2.circlepath",
                                    title: "Recurring Bills",
                                    detail: "\(recurringItems.filter(\.isActive).count)"
                                )
                            }

                            Divider().background(Theme.borderSubtle).padding(.leading, 54)

                            NavigationLink {
                                CategoriesView()
                            } label: {
                                settingsRow(
                                    icon: "square.grid.2x2",
                                    title: "Categories",
                                    detail: "\(categories.count)"
                                )
                            }

                            Divider().background(Theme.borderSubtle).padding(.leading, 54)

                            NavigationLink {
                                MerchantRulesView()
                            } label: {
                                settingsRow(
                                    icon: "sparkles",
                                    title: "Merchant Auto-Rules",
                                    detail: "\(rules.count)"
                                )
                            }

                            Divider().background(Theme.borderSubtle).padding(.leading, 54)

                            NavigationLink {
                                BankParserView()
                            } label: {
                                settingsRow(
                                    icon: "message.badge.filled.fill",
                                    title: "Bank SMS Parser",
                                    detail: "\(bankRules.count)"
                                )
                            }

                            Divider().background(Theme.borderSubtle).padding(.leading, 54)

                            HStack(spacing: 14) {
                                Image(systemName: "bell")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(Theme.textSecondary)
                                    .frame(width: 24)
                                Toggle("Apple Pay Alerts", isOn: $applePayNotifications)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(Theme.textPrimary)
                                    .tint(Theme.accentPositive)
                                    .onChange(of: applePayNotifications) { _, enabled in
                                        if enabled {
                                            Task { _ = await NotificationManager.requestPermission() }
                                        }
                                    }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)

                            Divider().background(Theme.borderSubtle).padding(.leading, 54)

                            HStack(spacing: 12) {
                                Image(systemName: "dollarsign.circle")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(Theme.textSecondary)
                                    .frame(width: 24)
                                Text("Currency")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(Theme.textPrimary)
                                Spacer(minLength: 8)
                                Picker("Currency", selection: currencyPickerSelection) {
                                    Text("Auto (\(Locale.current.currency?.identifier ?? "USD"))").tag("")
                                    ForEach(CurrencyFormatter.pickerCurrencies(including: currencyCode), id: \.code) { item in
                                        Text(item.name).tag(item.code)
                                    }
                                }
                                .pickerStyle(.menu)
                                .labelsHidden()
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .tint(Theme.textSecondary)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                        }
                    }

                    // Data Section
                    sectionHeader("DATA & PRIVACY")
                    MinimalCard(padding: 0, cornerRadius: 20) {
                        VStack(spacing: 0) {
                            Button {
                                Haptics.light()
                                onReplayTutorial?()
                            } label: {
                                settingsRow(icon: "book.pages", title: "App Walkthrough", detail: "Interactive guide")
                            }

                            Divider().background(Theme.borderSubtle).padding(.leading, 54)

                            Button {
                                showCSVImporter = true
                            } label: {
                                settingsRow(icon: "square.and.arrow.down", title: "Import Transactions (CSV)", detail: "Wallet / Bank")
                            }

                            Divider().background(Theme.borderSubtle).padding(.leading, 54)

                            if let csvURL {
                                ShareLink(item: csvURL) {
                                    settingsRow(icon: "tablecells", title: "Export CSV", detail: "All data")
                                }
                            } else {
                                Button {
                                    prepareExports()
                                } label: {
                                    settingsRow(icon: "tablecells", title: "Prepare CSV Export", detail: "")
                                }
                            }

                            Divider().background(Theme.borderSubtle).padding(.leading, 54)

                            if let jsonURL {
                                ShareLink(item: jsonURL) {
                                    settingsRow(icon: "curlybraces", title: "Export JSON Backup", detail: "All data")
                                }
                            }

                            Divider().background(Theme.borderSubtle).padding(.leading, 54)

                            Button(role: .destructive) {
                                showResetConfirmation = true
                            } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: "trash")
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(Theme.accentDanger)
                                        .frame(width: 24)
                                    Text("Clear All Transactions & Income")
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(Theme.accentDanger)
                                    Spacer()
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 14)
                            }
                        }
                    }

                    VStack(spacing: 4) {
                        Text("OpenExpense • 100% On-Device & Open Source")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Theme.textTertiary)
                        Text("No accounts, no cloud tracking, your data stays on your iPhone.")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.textTertiary.opacity(0.75))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 110)
            }
            .background(Theme.background)
            .scrollDismissesKeyboard(.interactively)
            .navigationBarHidden(true)
            .onAppear {
                budgetInput = String(format: "%.0f", budgetAmount)
                prepareExports()
            }
            .alert("Clear all entries?", isPresented: $showResetConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Clear Everything", role: .destructive) {
                    clearAllData()
                }
            } message: {
                Text("This permanently deletes all logged expenses and income entries from this device. Your categories remain intact.")
            }
            .fileImporter(
                isPresented: $showCSVImporter,
                allowedContentTypes: [.commaSeparatedText, .plainText],
                allowsMultipleSelection: false
            ) { result in
                handleCSVImport(result)
            }
            .alert("Import Complete", isPresented: Binding(
                get: { importMessage != nil },
                set: { if !$0 { importMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(importMessage ?? "")
            }
            .alert(
                "Switch Currency to \(pendingCurrencyChange?.newCode ?? "")?",
                isPresented: Binding(
                    get: { pendingCurrencyChange != nil },
                    set: { if !$0 { pendingCurrencyChange = nil } }
                )
            ) {
                Button("Convert Existing Data") {
                    if let pending = pendingCurrencyChange {
                        applyCurrencyChange(pending, convertExisting: true)
                    }
                    pendingCurrencyChange = nil
                }
                Button("Change Symbol Only") {
                    if let pending = pendingCurrencyChange {
                        applyCurrencyChange(pending, convertExisting: false)
                    }
                    pendingCurrencyChange = nil
                }
                Button("Cancel", role: .cancel) {
                    pendingCurrencyChange = nil
                }
            } message: {
                if let pending = pendingCurrencyChange {
                    Text("Convert your existing \(pending.oldCode) entries to \(pending.newCode) using current exchange rates (keeping their original \(pending.oldCode) amounts), or only change the display symbol?")
                }
            }
        }
    }

    private func handleCurrencySelectionChange(to newSelection: String) {
        let oldEffective = CurrencyFormatter.effectiveCode(for: currencyCode)
        let newEffective = CurrencyFormatter.effectiveCode(for: newSelection)

        guard oldEffective != newEffective else {
            currencyCode = newSelection
            return
        }

        let hasExistingData = !expenses.isEmpty || !income.isEmpty || !recurringItems.isEmpty
        if !hasExistingData {
            if budgetAmount > 0 {
                budgetAmount = ExchangeRateService.convert(budgetAmount, from: oldEffective, to: newEffective).rounded()
                budgetInput = String(format: "%.0f", budgetAmount)
            }
            currencyCode = newSelection
            prepareExports()
            return
        }

        pendingCurrencyChange = PendingCurrencyChange(
            rawSelection: newSelection,
            oldCode: oldEffective,
            newCode: newEffective
        )
    }

    private func applyCurrencyChange(_ change: PendingCurrencyChange, convertExisting: Bool) {
        if convertExisting {
            var updatedBudget = budgetAmount
            CurrencyMigrationService.migrateAll(
                from: change.oldCode,
                to: change.newCode,
                in: modelContext,
                budgetAmount: &updatedBudget
            )
            budgetAmount = updatedBudget
            budgetInput = String(format: "%.0f", budgetAmount)
        }
        currencyCode = change.rawSelection
        prepareExports()
        Haptics.success()
    }

    private func handleCSVImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            do {
                let stats = try CSVImporter.importCSV(from: url, in: modelContext)
                Haptics.success()
                importMessage = "Imported \(stats.importedCount) transactions (\(stats.skippedCount) skipped)."
                prepareExports()
            } catch {
                importMessage = "Could not import CSV: \(error.localizedDescription)"
            }
        case .failure(let error):
            importMessage = "Import failed: \(error.localizedDescription)"
        }
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .tracking(1.1)
            .foregroundStyle(Theme.textSecondary)
            .padding(.leading, 4)
    }

    private func settingsRow(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
                .frame(width: 24)
            Text(title)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Theme.textPrimary)
            Spacer()
            if !detail.isEmpty {
                Text(detail)
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.textTertiary)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.textTertiary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }

    private func prepareExports() {
        let csv = DataExporter.makeCSV(expenses: expenses, income: income)
        if let csvData = csv.data(using: .utf8) {
            csvURL = DataExporter.writeTempFile(data: csvData, filename: "OpenExpense-Export.csv")
        }
        if let jsonData = DataExporter.makeJSON(expenses: expenses, income: income) {
            jsonURL = DataExporter.writeTempFile(data: jsonData, filename: "OpenExpense-Backup.json")
        }
    }

    private func clearAllData() {
        Haptics.medium()
        for item in expenses { modelContext.delete(item) }
        for item in income { modelContext.delete(item) }
        try? modelContext.save()
        prepareExports()
    }
}
