import SwiftData
import SwiftUI

struct MerchantRulesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \MerchantRule.keyword) private var rules: [MerchantRule]
    @Query(sort: \Category.sortOrder) private var categories: [Category]

    @State private var showAddSheet = false
    @State private var keyword = ""
    @State private var selectedCategoryName = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Whenever Apple Pay logs a merchant matching one of these keywords, it automatically assigns the category.")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textSecondary)

                if rules.isEmpty {
                    MinimalEmptyState(
                        icon: "sparkles",
                        title: "No custom rules yet",
                        subtitle: "Built-in smart matching is active. Add a rule here or edit any transaction's category to teach OpenExpense."
                    )
                } else {
                    MinimalCard(padding: 0, cornerRadius: 20) {
                        VStack(spacing: 0) {
                            ForEach(Array(rules.enumerated()), id: \.element.id) { index, rule in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(rule.keyword)
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(Theme.textPrimary)
                                        Text("→ \(rule.categoryName)")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(Theme.textSecondary)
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
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)

                                if index < rules.count - 1 {
                                    Divider().background(Theme.borderSubtle).padding(.leading, 16)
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
        .navigationTitle("Merchant Auto-Rules")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    selectedCategoryName = categories.first?.name ?? "Other"
                    showAddSheet = true
                } label: {
                    Image(systemName: "plus")
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.textPrimary)
                }
            }
        }
        .sheet(isPresented: $showAddSheet) {
            NavigationStack {
                VStack(alignment: .leading, spacing: 18) {
                    TextField("Merchant keyword (e.g. joe & the juice)", text: $keyword)
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.textPrimary)
                        .padding(14)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Theme.border, lineWidth: 0.75)
                        )

                    Picker("Category", selection: $selectedCategoryName) {
                        ForEach(categories) { category in
                            Text(category.name).tag(category.name)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(height: 140)

                    Spacer()
                }
                .padding(20)
                .background(Theme.background)
                .dismissKeyboardOnSwipe()
                .navigationTitle("New Rule")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { showAddSheet = false }
                            .foregroundStyle(Theme.textSecondary)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            let clean = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !clean.isEmpty else { return }
                            CategorizationEngine.learnRule(
                                merchant: clean,
                                categoryName: selectedCategoryName,
                                in: modelContext
                            )
                            Haptics.success()
                            keyword = ""
                            showAddSheet = false
                        }
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.textPrimary)
                        .disabled(keyword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
            .presentationBackground(Theme.background)
        }
    }
}
