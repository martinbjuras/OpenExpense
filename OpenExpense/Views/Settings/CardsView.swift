import SwiftData
import SwiftUI

struct CardsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Card.sortOrder) private var cards: [Card]

    @State private var showAddSheet = false
    @State private var editingCard: Card?
    @State private var discoveredApplePayCards: [String] = []

    /// Apple Pay card names seen from Shortcuts that aren't yet matched to an existing Card.
    private var unlinkedApplePayCards: [String] {
        discoveredApplePayCards.filter { raw in
            let lowered = raw.lowercased()
            return !cards.contains { card in
                let key = card.effectiveMatchKeyword
                return !key.isEmpty && (lowered == key || lowered.contains(key) || key.contains(lowered))
            }
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Add your cards or accounts so you can classify spending by source and auto-match them when tapping Apple Pay.")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textSecondary)

                if !unlinkedApplePayCards.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("DETECTED FROM APPLE PAY")
                            .font(.system(size: 11, weight: .semibold))
                            .tracking(1.1)
                            .foregroundStyle(Theme.textSecondary)
                            .padding(.leading, 4)

                        MinimalCard(padding: 0, cornerRadius: 18) {
                            VStack(spacing: 0) {
                                ForEach(Array(unlinkedApplePayCards.enumerated()), id: \.element) { index, apCard in
                                    HStack(spacing: 12) {
                                        Image(systemName: "wave.3.right")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(Theme.accentPositive)
                                        Text(apCard)
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(Theme.textPrimary)
                                            .lineLimit(1)
                                        Spacer()
                                        Button {
                                            importApplePayCard(apCard)
                                        } label: {
                                            Text("Import")
                                                .font(.system(size: 12, weight: .semibold))
                                                .foregroundStyle(Theme.buttonPrimaryFg)
                                                .padding(.horizontal, 11)
                                                .padding(.vertical, 6)
                                                .background(Theme.buttonPrimaryBg, in: Capsule())
                                        }
                                        .buttonStyle(PressableButtonStyle())

                                        Button {
                                            Haptics.light()
                                            ApplePayCardStore.remove(apCard)
                                            withAnimation(Theme.springSnappy) {
                                                discoveredApplePayCards = ApplePayCardStore.discoveredNames
                                            }
                                        } label: {
                                            Image(systemName: "xmark")
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundStyle(Theme.textTertiary)
                                                .frame(width: 24, height: 24)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 11)

                                    if index < unlinkedApplePayCards.count - 1 {
                                        Divider().background(Theme.borderSubtle).padding(.leading, 40)
                                    }
                                }
                            }
                        }
                    }
                }

                if cards.isEmpty {
                    MinimalEmptyState(
                        icon: "creditcard",
                        title: "No cards added yet",
                        subtitle: "Tap + to add cards like Main Card, Bills, or Groceries."
                    )
                } else {
                    MinimalCard(padding: 0, cornerRadius: 20) {
                        VStack(spacing: 0) {
                            ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                                HStack(spacing: 14) {
                                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                                        .fill(card.color)
                                        .frame(width: 4, height: 34)

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(card.name)
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(Theme.textPrimary)

                                        HStack(spacing: 6) {
                                            if !card.subtitle.isEmpty {
                                                Text(card.subtitle)
                                                    .font(.system(size: 12))
                                                    .foregroundStyle(Theme.textSecondary)
                                                    .lineLimit(1)
                                            }
                                            if !card.defaultCategoryName.isEmpty {
                                                Text("• Default: \(card.defaultCategoryName)")
                                                    .font(.system(size: 11, weight: .medium))
                                                    .foregroundStyle(Theme.textTertiary)
                                                    .lineLimit(1)
                                            }
                                        }
                                    }

                                    Spacer()

                                    Button {
                                        deleteCard(card)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 13))
                                            .foregroundStyle(Theme.textTertiary)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 13)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    Haptics.light()
                                    editingCard = card
                                }

                                if index < cards.count - 1 {
                                    Divider().background(Theme.borderSubtle).padding(.leading, 34)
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
        .navigationTitle("Cards")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showAddSheet = true
                } label: {
                    Image(systemName: "plus")
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.textPrimary)
                }
            }
        }
        .sheet(isPresented: $showAddSheet) {
            CardEditorSheet(card: nil)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Theme.background)
        }
        .sheet(item: $editingCard) { card in
            CardEditorSheet(card: card)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Theme.background)
        }
        .onAppear {
            discoveredApplePayCards = ApplePayCardStore.discoveredNames
        }
    }

    private func importApplePayCard(_ applePayName: String) {
        let nextOrder = (cards.map(\.sortOrder).max() ?? -1) + 1
        let newCard = Card(
            name: applePayName,
            subtitle: "Imported from Apple Pay",
            applePayMatch: applePayName,
            colorHex: "34D399",
            sortOrder: nextOrder
        )
        modelContext.insert(newCard)
        try? modelContext.save()
        Haptics.success()
    }

    private func deleteCard(_ card: Card) {
        Haptics.medium()
        withAnimation(Theme.springSnappy) {
            modelContext.delete(card)
            try? modelContext.save()
        }
    }
}

struct CardEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Card.sortOrder) private var existingCards: [Card]
    @Query(sort: \Category.sortOrder) private var categories: [Category]

    let card: Card?

    @State private var name: String
    @State private var subtitle: String
    @State private var applePayMatch: String
    @State private var defaultCategoryName: String
    @State private var colorHex: String
    @State private var customColor: Color

    private let colorOptions = [
        "FFFFFF", "34D399", "3B82F6", "F59E0B",
        "EC4899", "8B5CF6", "14B8A6", "F87171"
    ]

    init(card: Card?) {
        self.card = card
        _name = State(initialValue: card?.name ?? "")
        _subtitle = State(initialValue: card?.subtitle ?? "")
        _applePayMatch = State(initialValue: card?.applePayMatch ?? "")
        _defaultCategoryName = State(initialValue: card?.defaultCategoryName ?? "")
        let initialHex = card?.colorHex ?? "34D399"
        _colorHex = State(initialValue: initialHex)
        _customColor = State(initialValue: Color(hex: initialHex))
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    MinimalCard(padding: 16, cornerRadius: 18) {
                        VStack(spacing: 14) {
                            fieldRow(label: "Card Name") {
                                TextField("e.g. Main Card, Bills, Groceries", text: $name)
                                    .multilineTextAlignment(.trailing)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Theme.textPrimary)
                            }

                            Divider().background(Theme.borderSubtle)

                            fieldRow(label: "Purpose / Source") {
                                TextField("e.g. Everyday, Rent & bills, Shared", text: $subtitle)
                                    .multilineTextAlignment(.trailing)
                                    .font(.system(size: 14))
                                    .foregroundStyle(Theme.textPrimary)
                            }

                            Divider().background(Theme.borderSubtle)

                            fieldRow(label: "Apple Pay Match") {
                                TextField("Optional (defaults to name)", text: $applePayMatch)
                                    .multilineTextAlignment(.trailing)
                                    .font(.system(size: 14))
                                    .foregroundStyle(Theme.textPrimary)
                            }
                        }
                    }

                    if !ApplePayCardStore.discoveredNames.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("CHOOSE FROM APPLE PAY")
                                .font(.system(size: 11, weight: .semibold))
                                .tracking(1.1)
                                .foregroundStyle(Theme.textSecondary)
                                .padding(.leading, 4)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(ApplePayCardStore.discoveredNames, id: \.self) { apName in
                                        let isSelected = applePayMatch.caseInsensitiveCompare(apName) == .orderedSame
                                        Button {
                                            Haptics.selection()
                                            withAnimation(Theme.springSnappy) {
                                                applePayMatch = apName
                                                if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                                    name = apName
                                                }
                                            }
                                        } label: {
                                            HStack(spacing: 5) {
                                                Image(systemName: "wave.3.right")
                                                    .font(.system(size: 10, weight: .semibold))
                                                Text(apName)
                                                    .font(.system(size: 12, weight: .semibold))
                                            }
                                            .foregroundStyle(isSelected ? Theme.buttonPrimaryFg : Theme.textPrimary)
                                            .padding(.horizontal, 12)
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
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("DEFAULT CATEGORY (OPTIONAL)")
                            .font(.system(size: 11, weight: .semibold))
                            .tracking(1.1)
                            .foregroundStyle(Theme.textSecondary)
                            .padding(.leading, 4)

                        Text("If Apple Pay logs an unknown merchant on this card, OpenExpense will assign this category automatically.")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.textTertiary)
                            .padding(.leading, 4)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                categoryPill(label: "None", isSelected: defaultCategoryName.isEmpty) {
                                    defaultCategoryName = ""
                                }
                                ForEach(categories) { category in
                                    categoryPill(
                                        label: category.name,
                                        isSelected: defaultCategoryName.caseInsensitiveCompare(category.name) == .orderedSame
                                    ) {
                                        defaultCategoryName = category.name
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("ACCENT COLOR")
                            .font(.system(size: 11, weight: .semibold))
                            .tracking(1.1)
                            .foregroundStyle(Theme.textSecondary)
                            .padding(.leading, 4)

                        HStack(spacing: 12) {
                            ForEach(colorOptions, id: \.self) { hex in
                                Circle()
                                    .fill(Color(hex: hex))
                                    .frame(width: 26, height: 26)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Theme.border, lineWidth: 0.75)
                                    )
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Theme.textPrimary, lineWidth: colorHex.caseInsensitiveCompare(hex) == .orderedSame ? 2.5 : 0)
                                            .padding(-4)
                                    )
                                    .onTapGesture {
                                        Haptics.selection()
                                        colorHex = hex
                                        customColor = Color(hex: hex)
                                    }
                            }

                            ColorPicker("", selection: $customColor, supportsOpacity: false)
                                .labelsHidden()
                                .onChange(of: customColor) { _, newColor in
                                    colorHex = newColor.toHex()
                                }
                        }
                        .padding(.leading, 4)
                    }
                }
                .padding(20)
            }
            .background(Theme.background)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(card == nil ? "New Card" : "Edit Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.textSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveCard() }
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.textPrimary)
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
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

    private func categoryPill(label: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.selection()
            withAnimation(Theme.springSnappy) {
                action()
            }
        } label: {
            Text(label)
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

    private func saveCard() {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return }

        if let card {
            card.name = cleanName
            card.subtitle = subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
            card.applePayMatch = applePayMatch.trimmingCharacters(in: .whitespacesAndNewlines)
            card.defaultCategoryName = defaultCategoryName
            card.colorHex = colorHex
        } else {
            let nextOrder = (existingCards.map(\.sortOrder).max() ?? -1) + 1
            let newCard = Card(
                name: cleanName,
                subtitle: subtitle.trimmingCharacters(in: .whitespacesAndNewlines),
                applePayMatch: applePayMatch.trimmingCharacters(in: .whitespacesAndNewlines),
                defaultCategoryName: defaultCategoryName,
                colorHex: colorHex,
                sortOrder: nextOrder
            )
            modelContext.insert(newCard)
        }

        try? modelContext.save()
        Haptics.success()
        dismiss()
    }
}
