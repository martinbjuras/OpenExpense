import SwiftData
import SwiftUI

struct BankParserView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \BankParseRule.name) private var rules: [BankParseRule]

    @State private var showAddRule = false
    @State private var editingRule: BankParseRule?
    @State private var testMessage = ""
    @State private var testResultText: String?

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Bank SMS & Alerts")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                    Text("For banks that don't use Apple Pay, wire an iOS Shortcuts Message automation to OpenExpense's \"Log Bank Notification or SMS\" action.")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.textSecondary)
                }

                // Shortcuts quick setup
                MinimalCard(padding: 16, cornerRadius: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("SHORTCUTS SETUP")
                            .font(.system(size: 10, weight: .semibold))
                            .tracking(1.1)
                            .foregroundStyle(Theme.textSecondary)
                        Text("1. Open Shortcuts → Automation → + → Message\n2. Filter by your bank's sender name or keyword (e.g. \"spent\")\n3. Choose Run Immediately → add \"Log Bank Notification or SMS\"\n4. Pass Shortcut Input into the Message field")
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                // Live Tester
                MinimalCard(padding: 16, cornerRadius: 18) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("LIVE MESSAGE TESTER")
                            .font(.system(size: 10, weight: .semibold))
                            .tracking(1.1)
                            .foregroundStyle(Theme.textSecondary)

                        TextField("Paste a sample bank SMS (e.g. Spent $14.50 at Cafe)", text: $testMessage, axis: .vertical)
                            .lineLimit(2...4)
                            .font(.system(size: 14))
                            .foregroundStyle(Theme.textPrimary)
                            .padding(12)
                            .background(Theme.surfaceElevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                        Button {
                            runTest()
                        } label: {
                            Text("Test Parser")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Theme.buttonPrimaryFg)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Theme.buttonPrimaryBg, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(PressableButtonStyle())
                        .disabled(testMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                        if let testResultText {
                            Text(testResultText)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Theme.accentPositive)
                        }
                    }
                }

                // Custom Rules List
                VStack(alignment: .leading, spacing: 8) {
                    Text("CUSTOM BANK RULES")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1.1)
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.leading, 4)

                    if rules.isEmpty {
                        MinimalCard(padding: 16, cornerRadius: 18) {
                            Text("Smart auto-parsing works out of the box. Tap + to add custom rules for specific banks, cards, or regex patterns.")
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.textSecondary)
                        }
                    } else {
                        MinimalCard(padding: 0, cornerRadius: 18) {
                            VStack(spacing: 0) {
                                ForEach(Array(rules.enumerated()), id: \.element.id) { index, rule in
                                    HStack(spacing: 12) {
                                        CategoryBadge(
                                            icon: rule.isIncome ? "arrow.down.left" : "message.fill",
                                            color: rule.isIncome ? Theme.accentPositive : (rule.card?.color ?? .white),
                                            size: 36
                                        )
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(rule.name)
                                                .font(.system(size: 15, weight: .semibold))
                                                .foregroundStyle(Theme.textPrimary)
                                            HStack(spacing: 6) {
                                                Text("Matches \"\(rule.triggerKeyword)\"")
                                                    .font(.system(size: 12))
                                                    .foregroundStyle(Theme.textSecondary)
                                                if let card = rule.card {
                                                    Text("• \(card.name)")
                                                        .font(.system(size: 12))
                                                        .foregroundStyle(Theme.textTertiary)
                                                }
                                            }
                                        }
                                        Spacer()
                                        Button {
                                            Haptics.medium()
                                            modelContext.delete(rule)
                                            try? modelContext.save()
                                        } label: {
                                            Image(systemName: "trash")
                                                .font(.system(size: 13))
                                                .foregroundStyle(Theme.textTertiary)
                                        }
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 12)
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        editingRule = rule
                                    }

                                    if index < rules.count - 1 {
                                        Divider().background(Theme.borderSubtle).padding(.leading, 62)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(20)
            .padding(.bottom, 60)
        }
        .background(Theme.background)
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Bank SMS Parser")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showAddRule = true
                } label: {
                    Image(systemName: "plus")
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.textPrimary)
                }
            }
        }
        .sheet(isPresented: $showAddRule) {
            BankRuleEditorSheet(rule: nil)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Theme.background)
        }
        .sheet(item: $editingRule) { rule in
            BankRuleEditorSheet(rule: rule)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Theme.background)
        }
    }

    private func runTest() {
        Haptics.light()
        if let parsed = BankMessageParser.parse(testMessage, rules: rules) {
            let kind = parsed.isIncome ? "Income" : "Expense"
            let cardPart = parsed.matchedRule?.card.map { " • \($0.name)" } ?? ""
            testResultText = "\(kind): \(CurrencyFormatter.format(parsed.amount)) at \(parsed.merchant)\(cardPart)"
        } else {
            testResultText = "Couldn't extract an amount. Try adding a custom regex rule below."
        }
    }
}

struct BankRuleEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Card.sortOrder) private var cards: [Card]
    @Query(sort: \Category.sortOrder) private var categories: [Category]

    let rule: BankParseRule?

    @State private var name: String
    @State private var triggerKeyword: String
    @State private var amountRegex: String
    @State private var merchantRegex: String
    @State private var isIncome: Bool
    @State private var selectedCard: Card?
    @State private var defaultCategoryName: String

    init(rule: BankParseRule?) {
        self.rule = rule
        _name = State(initialValue: rule?.name ?? "")
        _triggerKeyword = State(initialValue: rule?.triggerKeyword ?? "")
        _amountRegex = State(initialValue: rule?.amountRegex ?? "")
        _merchantRegex = State(initialValue: rule?.merchantRegex ?? "")
        _isIncome = State(initialValue: rule?.isIncome ?? false)
        _selectedCard = State(initialValue: rule?.card)
        _defaultCategoryName = State(initialValue: rule?.defaultCategoryName ?? "")
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    MinimalCard(padding: 16, cornerRadius: 18) {
                        VStack(spacing: 14) {
                            fieldRow(label: "Rule Name") {
                                TextField("e.g. Checking Bank SMS", text: $name)
                                    .multilineTextAlignment(.trailing)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Theme.textPrimary)
                            }
                            Divider().background(Theme.borderSubtle)
                            fieldRow(label: "Trigger Keyword") {
                                TextField("e.g. purchased, debited", text: $triggerKeyword)
                                    .multilineTextAlignment(.trailing)
                                    .font(.system(size: 14))
                                    .foregroundStyle(Theme.textPrimary)
                            }
                            Divider().background(Theme.borderSubtle)
                            Toggle("Log as Income", isOn: $isIncome)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                                .tint(Theme.accentPositive)
                        }
                    }

                    MinimalCard(padding: 16, cornerRadius: 18) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("CUSTOM REGEX (OPTIONAL)")
                                .font(.system(size: 10, weight: .semibold))
                                .tracking(1.1)
                                .foregroundStyle(Theme.textSecondary)
                            Text("Leave empty to use built-in smart parsing. Use capture group 1, e.g. amount:\\s*([0-9.]+)")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.textTertiary)
                            TextField("Amount regex (optional)", text: $amountRegex)
                                .font(.system(size: 13, design: .monospaced))
                                .foregroundStyle(Theme.textPrimary)
                                .padding(10)
                                .background(Theme.surfaceElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            TextField("Merchant regex (optional)", text: $merchantRegex)
                                .font(.system(size: 13, design: .monospaced))
                                .foregroundStyle(Theme.textPrimary)
                                .padding(10)
                                .background(Theme.surfaceElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }

                    if !cards.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("ASSIGN TO CARD")
                                .font(.system(size: 11, weight: .semibold))
                                .tracking(1.1)
                                .foregroundStyle(Theme.textSecondary)
                                .padding(.leading, 4)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    pill("None", isSelected: selectedCard == nil) { selectedCard = nil }
                                    ForEach(cards) { card in
                                        pill(card.name, isSelected: selectedCard?.id == card.id) { selectedCard = card }
                                    }
                                }
                            }
                        }
                    }

                    if !isIncome {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("DEFAULT CATEGORY (OPTIONAL)")
                                .font(.system(size: 11, weight: .semibold))
                                .tracking(1.1)
                                .foregroundStyle(Theme.textSecondary)
                                .padding(.leading, 4)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    pill("Auto", isSelected: defaultCategoryName.isEmpty) { defaultCategoryName = "" }
                                    ForEach(categories) { cat in
                                        pill(cat.name, isSelected: defaultCategoryName == cat.name) { defaultCategoryName = cat.name }
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(Theme.background)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(rule == nil ? "New Bank Rule" : "Edit Bank Rule")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.textSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.textPrimary)
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                                  triggerKeyword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func fieldRow<Content: View>(label: String, @ViewBuilder content: () -> Content) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
            Spacer()
            content()
        }
    }

    private func pill(_ text: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.selection()
            withAnimation(Theme.springSnappy) { action() }
        } label: {
            Text(text)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(isSelected ? Theme.buttonPrimaryFg : Theme.textPrimary)
                .padding(.horizontal, 13)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(isSelected ? Theme.buttonPrimaryBg : Theme.surface)
                        .overlay(
                            Capsule()
                                .strokeBorder(isSelected ? Color.clear : Theme.border, lineWidth: 0.75)
                        )
                )
        }
        .buttonStyle(PressableButtonStyle())
    }

    private func save() {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanKey = triggerKeyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty, !cleanKey.isEmpty else { return }

        if let rule {
            rule.name = cleanName
            rule.triggerKeyword = cleanKey
            rule.amountRegex = amountRegex.trimmingCharacters(in: .whitespacesAndNewlines)
            rule.merchantRegex = merchantRegex.trimmingCharacters(in: .whitespacesAndNewlines)
            rule.isIncome = isIncome
            rule.card = selectedCard
            rule.defaultCategoryName = defaultCategoryName
        } else {
            let newRule = BankParseRule(
                name: cleanName,
                triggerKeyword: cleanKey,
                amountRegex: amountRegex.trimmingCharacters(in: .whitespacesAndNewlines),
                merchantRegex: merchantRegex.trimmingCharacters(in: .whitespacesAndNewlines),
                isIncome: isIncome,
                card: selectedCard,
                defaultCategoryName: defaultCategoryName
            )
            modelContext.insert(newRule)
        }
        try? modelContext.save()
        Haptics.success()
        dismiss()
    }
}
