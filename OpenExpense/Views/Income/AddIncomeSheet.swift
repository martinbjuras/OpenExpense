import SwiftData
import SwiftUI

struct AddIncomeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Card.sortOrder) private var cards: [Card]

    @AppStorage("lastIncomeAccountLabel") private var lastAccountLabel = ""

    @State private var amountText = ""
    @State private var entryCurrencyCode: String = CurrencyFormatter.currentCurrencyCode
    @State private var source = ""
    @State private var accountLabel = ""
    @State private var selectedCard: Card?
    @State private var note = ""
    @State private var date: Date = .now
    @State private var showDatePicker = false

    private let quickSources = ["Salary", "Freelance", "Bonus", "Transfer", "Refund"]

    private var parsedAmount: Double {
        Double(amountText) ?? 0
    }

    private var homeCurrencyCode: String {
        CurrencyFormatter.currentCurrencyCode
    }

    private var isForeignCurrency: Bool {
        entryCurrencyCode.uppercased() != homeCurrencyCode.uppercased()
    }

    private var convertedAmount: Double {
        guard isForeignCurrency else { return parsedAmount }
        return ExchangeRateService.convert(parsedAmount, from: entryCurrencyCode, to: homeCurrencyCode)
    }

    private var displayAmount: String {
        let symbol = CurrencyFormatter.symbol(for: entryCurrencyCode)
        if amountText.isEmpty {
            return "+\(symbol)0"
        }
        return "+\(symbol)\(amountText)"
    }

    private var canSave: Bool {
        parsedAmount > 0
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Log Income")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()

                Menu {
                    ForEach(CurrencyFormatter.pickerCurrencies(including: entryCurrencyCode), id: \.code) { item in
                        Button {
                            Haptics.selection()
                            withAnimation(Theme.springSnappy) {
                                entryCurrencyCode = item.code
                            }
                        } label: {
                            HStack {
                                Text(item.name)
                                if entryCurrencyCode == item.code {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(entryCurrencyCode)
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundStyle(isForeignCurrency ? Theme.buttonPrimaryFg : Theme.textSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(isForeignCurrency ? Theme.buttonPrimaryBg : Theme.surfaceElevated, in: Capsule())
                }

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 30, height: 30)
                        .background(Theme.surfaceElevated, in: Circle())
                }
                .buttonStyle(PressableButtonStyle())
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)

            Spacer(minLength: 8)

            VStack(spacing: 4) {
                Text(displayAmount)
                    .font(.system(size: 52, weight: .bold, design: .rounded))
                    .foregroundStyle(amountText.isEmpty ? Theme.textTertiary : Theme.accentPositive)
                    .contentTransition(.numericText())
                    .animation(Theme.springSnappy, value: amountText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)

                if isForeignCurrency && parsedAmount > 0 {
                    Text("≈ \(CurrencyFormatter.format(convertedAmount, currencyCode: homeCurrencyCode, showSign: true))")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.textSecondary)
                        .contentTransition(.numericText())
                        .transition(.opacity)
                }
            }
            .padding(.horizontal, 24)

            Spacer(minLength: 12)

            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    Image(systemName: "briefcase")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.textTertiary)
                    TextField("Source (e.g. Monthly Salary)", text: $source)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Theme.textPrimary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Theme.border, lineWidth: 0.75)
                )

                HStack(spacing: 10) {
                    if selectedCard == nil {
                        HStack(spacing: 8) {
                            Image(systemName: "building.columns")
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.textTertiary)
                            TextField("Account (optional, e.g. Bank)", text: $accountLabel)
                                .font(.system(size: 14))
                                .foregroundStyle(Theme.textPrimary)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Theme.border, lineWidth: 0.75)
                        )
                    } else if let selectedCard {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(selectedCard.color)
                                .frame(width: 8, height: 8)
                            Text("Into \(selectedCard.name)")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            Button {
                                Haptics.light()
                                withAnimation(Theme.springSnappy) {
                                    self.selectedCard = nil
                                }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 14))
                                    .foregroundStyle(Theme.textTertiary)
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Theme.border, lineWidth: 0.75)
                        )
                    }

                    Button {
                        Haptics.light()
                        withAnimation(Theme.springSnappy) {
                            showDatePicker.toggle()
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "calendar")
                                .font(.system(size: 13))
                            Text(shortDate)
                                .font(.system(size: 13, weight: .medium))
                        }
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Theme.border, lineWidth: 0.75)
                        )
                    }
                    .buttonStyle(PressableButtonStyle())
                }

                if showDatePicker {
                    DatePicker("Date", selection: $date, displayedComponents: [.date])
                        .datePickerStyle(.compact)
                        .labelsHidden()
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
            }
            .padding(.horizontal, 20)

            // Optional Card picker strip (relate income to a card/bank if desired)
            if !cards.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(cards) { card in
                            let isSelected = selectedCard?.id == card.id
                            Button {
                                Haptics.selection()
                                withAnimation(Theme.springSnappy) {
                                    selectedCard = isSelected ? nil : card
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(isSelected ? Theme.buttonPrimaryFg : card.color)
                                        .frame(width: 7, height: 7)
                                    Text(card.name)
                                        .font(.system(size: 12, weight: .semibold))
                                }
                                .foregroundStyle(isSelected ? Theme.buttonPrimaryFg : Theme.textPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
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
                    .padding(.horizontal, 20)
                }
                .padding(.top, 12)
            }

            // Quick source pills
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(quickSources, id: \.self) { preset in
                        let isSelected = source.caseInsensitiveCompare(preset) == .orderedSame
                        Button {
                            Haptics.selection()
                            withAnimation(Theme.springSnappy) {
                                source = preset
                            }
                        } label: {
                            Text(preset)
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
                }
                .padding(.horizontal, 20)
            }
            .padding(.vertical, 14)

            MinimalNumpad(amountText: $amountText)
                .padding(.horizontal, 20)

            Button {
                saveIncome()
            } label: {
                Text("Add Income")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(canSave ? Theme.buttonPrimaryFg : Theme.textTertiary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(canSave ? Theme.accentPositive : Theme.surfaceElevated)
                    )
            }
            .buttonStyle(PressableButtonStyle())
            .disabled(!canSave)
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 16)
        }
        .background(Theme.background)
        .dismissKeyboardOnSwipe()
        .onAppear {
            accountLabel = lastAccountLabel
        }
    }

    private var shortDate: String {
        if Calendar.current.isDateInToday(date) { return "Today" }
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: date)
    }

    private func saveIncome() {
        guard parsedAmount > 0 else { return }
        let cleanSource = source.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanAccount = accountLabel.trimmingCharacters(in: .whitespacesAndNewlines)

        if selectedCard == nil && !cleanAccount.isEmpty {
            lastAccountLabel = cleanAccount
        }

        let entry = IncomeEntry(
            amount: convertedAmount,
            source: cleanSource.isEmpty ? "Income" : cleanSource,
            accountLabel: selectedCard?.name ?? cleanAccount,
            date: date,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            originalAmount: isForeignCurrency ? parsedAmount : nil,
            originalCurrency: isForeignCurrency ? entryCurrencyCode : nil,
            card: selectedCard
        )
        modelContext.insert(entry)
        try? modelContext.save()
        Haptics.success()
        dismiss()
    }
}
