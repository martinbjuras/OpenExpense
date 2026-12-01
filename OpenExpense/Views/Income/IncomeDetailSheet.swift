import SwiftData
import SwiftUI

struct IncomeDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Card.sortOrder) private var cards: [Card]

    @Bindable var entry: IncomeEntry

    @State private var amountText: String
    @State private var source: String
    @State private var accountLabel: String
    @State private var note: String
    @State private var date: Date
    @State private var selectedCard: Card?

    init(entry: IncomeEntry) {
        self.entry = entry
        _amountText = State(initialValue: String(format: "%.2f", entry.amount))
        _source = State(initialValue: entry.source)
        _accountLabel = State(initialValue: entry.accountLabel)
        _note = State(initialValue: entry.note)
        _date = State(initialValue: entry.date)
        _selectedCard = State(initialValue: entry.card)
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    if let origAmount = entry.originalAmount,
                       let origCurrency = entry.originalCurrency {
                        HStack(spacing: 8) {
                            Image(systemName: "globe")
                                .font(.system(size: 13, weight: .semibold))
                            Text("Originally \(CurrencyFormatter.format(origAmount, currencyCode: origCurrency)) • edit converted amount below if bank FX differed")
                                .font(.system(size: 12, weight: .medium))
                        }
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Theme.border, lineWidth: 0.75)
                        )
                    }

                    MinimalCard(padding: 16, cornerRadius: 18) {
                        VStack(spacing: 14) {
                            fieldRow(label: "Amount (\(CurrencyFormatter.currentSymbol))") {
                                TextField("0.00", text: $amountText)
                                    .keyboardType(.decimalPad)
                                    .multilineTextAlignment(.trailing)
                                    .font(.system(size: 18, weight: .bold, design: .rounded))
                                    .foregroundStyle(Theme.accentPositive)
                            }

                            Divider().background(Theme.borderSubtle)

                            fieldRow(label: "Source") {
                                TextField("e.g. Monthly Salary", text: $source)
                                    .multilineTextAlignment(.trailing)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(Theme.textPrimary)
                            }

                            if selectedCard == nil {
                                Divider().background(Theme.borderSubtle)

                                fieldRow(label: "Account") {
                                    TextField("Optional (e.g. Checking)", text: $accountLabel)
                                        .multilineTextAlignment(.trailing)
                                        .font(.system(size: 15))
                                        .foregroundStyle(Theme.textPrimary)
                                }
                            }

                            Divider().background(Theme.borderSubtle)

                            fieldRow(label: "Note") {
                                TextField("Optional", text: $note)
                                    .multilineTextAlignment(.trailing)
                                    .font(.system(size: 15))
                                    .foregroundStyle(Theme.textPrimary)
                            }

                            Divider().background(Theme.borderSubtle)

                            DatePicker("Date", selection: $date, displayedComponents: [.date])
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                                }
                    }

                    if !cards.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("CARD / ACCOUNT")
                                .font(.system(size: 11, weight: .semibold))
                                .tracking(1.1)
                                .foregroundStyle(Theme.textSecondary)
                                .padding(.leading, 4)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    Button {
                                        Haptics.selection()
                                        withAnimation(Theme.springSnappy) {
                                            selectedCard = nil
                                        }
                                    } label: {
                                        Text("Other Account")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(selectedCard == nil ? Theme.buttonPrimaryFg : Theme.textPrimary)
                                            .padding(.horizontal, 13)
                                            .padding(.vertical, 9)
                                            .background(
                                                Capsule()
                                                    .fill(selectedCard == nil ? Theme.buttonPrimaryBg : Theme.surface)
                                                    .overlay(
                                                        Capsule()
                                                            .strokeBorder(selectedCard == nil ? Color.clear : Theme.border, lineWidth: 0.75)
                                                    )
                                            )
                                    }
                                    .buttonStyle(PressableButtonStyle())

                                    ForEach(cards) { card in
                                        let isSelected = selectedCard?.id == card.id
                                        Button {
                                            Haptics.selection()
                                            withAnimation(Theme.springSnappy) {
                                                selectedCard = card
                                            }
                                        } label: {
                                            HStack(spacing: 6) {
                                                Circle()
                                                    .fill(isSelected ? Theme.buttonPrimaryFg : card.color)
                                                    .frame(width: 7, height: 7)
                                                Text(card.name)
                                                    .font(.system(size: 13, weight: .semibold))
                                            }
                                            .foregroundStyle(isSelected ? Theme.buttonPrimaryFg : Theme.textPrimary)
                                            .padding(.horizontal, 13)
                                            .padding(.vertical, 9)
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
                                }
                            }
                        }
                    }

                    Button(role: .destructive) {
                        Haptics.medium()
                        modelContext.delete(entry)
                        try? modelContext.save()
                        dismiss()
                    } label: {
                        Text("Delete Payment")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.accentDanger)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(Theme.border, lineWidth: 0.75)
                            )
                    }
                    .buttonStyle(PressableButtonStyle())
                }
                .padding(20)
            }
            .background(Theme.background)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Income Payment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.textSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveChanges() }
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.textPrimary)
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

    private func saveChanges() {
        if let parsed = CategorizationEngine.parseAmount(from: amountText), parsed > 0 {
            entry.amount = parsed
        }
        let cleanSource = source.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanSource.isEmpty {
            entry.source = cleanSource
        }
        entry.card = selectedCard
        entry.accountLabel = selectedCard?.name ?? accountLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.date = date

        try? modelContext.save()
        Haptics.success()
        dismiss()
    }
}
