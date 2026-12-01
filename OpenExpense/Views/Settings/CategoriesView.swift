import SwiftData
import SwiftUI

struct CategoriesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Category.sortOrder) private var categories: [Category]

    @State private var showAddSheet = false
    @State private var newName = ""
    @State private var selectedIcon = "tag.fill"
    @State private var selectedHex = "3B82F6"
    @State private var customColor = Color(hex: "3B82F6")

    private let iconOptions = [
        "fork.knife", "cup.and.saucer.fill", "basket.fill", "car.fill",
        "bag.fill", "bolt.fill", "play.fill", "heart.fill",
        "house.fill", "airplane", "book.fill", "dumbbell.fill",
        "gift.fill", "pawprint.fill", "wrench.fill", "tag.fill"
    ]

    private let colorOptions = [
        "F59E0B", "10B981", "3B82F6", "EC4899",
        "8B5CF6", "EF4444", "14B8A6", "F97316", "71717A"
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 12) {
                MinimalCard(padding: 0, cornerRadius: 20) {
                    VStack(spacing: 0) {
                        ForEach(Array(categories.enumerated()), id: \.element.id) { index, category in
                            HStack(spacing: 14) {
                                CategoryBadge(icon: category.icon, color: category.color, size: 36)
                                Text(category.name)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                Spacer()
                                if categories.count > 1 {
                                    Button {
                                        deleteCategory(category)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 13))
                                            .foregroundStyle(Theme.textTertiary)
                                    }
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)

                            if index < categories.count - 1 {
                                Divider().background(Theme.borderSubtle).padding(.leading, 64)
                            }
                        }
                    }
                }
            }
            .padding(20)
            .padding(.bottom, 60)
        }
        .background(Theme.background)
        .navigationTitle("Categories")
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
            addCategorySheet
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
                .presentationBackground(Theme.background)
        }
    }

    private var addCategorySheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                TextField("Category name", text: $newName)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Theme.textPrimary)
                    .padding(14)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Theme.border, lineWidth: 0.75)
                    )

                // Color picker
                HStack(spacing: 10) {
                    ForEach(colorOptions, id: \.self) { hex in
                        Circle()
                            .fill(Color(hex: hex))
                            .frame(width: 26, height: 26)
                            .overlay(
                                Circle()
                                    .strokeBorder(Theme.textPrimary, lineWidth: selectedHex.caseInsensitiveCompare(hex) == .orderedSame ? 2.5 : 0)
                                    .padding(-3)
                            )
                            .onTapGesture {
                                Haptics.selection()
                                selectedHex = hex
                                customColor = Color(hex: hex)
                            }
                    }

                    ColorPicker("", selection: $customColor, supportsOpacity: false)
                        .labelsHidden()
                        .onChange(of: customColor) { _, newColor in
                            selectedHex = newColor.toHex()
                        }
                }

                // Icon grid
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 12) {
                    ForEach(iconOptions, id: \.self) { icon in
                        let isSelected = selectedIcon == icon
                        Image(systemName: icon)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(isSelected ? Theme.buttonPrimaryFg : Theme.textSecondary)
                            .frame(width: 36, height: 36)
                            .background(isSelected ? Theme.buttonPrimaryBg : Theme.surfaceElevated, in: Circle())
                            .onTapGesture {
                                Haptics.selection()
                                selectedIcon = icon
                            }
                    }
                }

                Spacer()
            }
            .padding(20)
            .background(Theme.background)
            .dismissKeyboardOnSwipe()
            .navigationTitle("New Category")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showAddSheet = false }
                        .foregroundStyle(Theme.textSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        addCategory()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.textPrimary)
                    .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func addCategory() {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let nextOrder = (categories.map(\.sortOrder).max() ?? 0) + 1
        let category = Category(name: trimmed, icon: selectedIcon, colorHex: selectedHex, sortOrder: nextOrder)
        modelContext.insert(category)
        try? modelContext.save()
        Haptics.success()
        newName = ""
        showAddSheet = false
    }

    private func deleteCategory(_ category: Category) {
        Haptics.medium()
        withAnimation(Theme.springSnappy) {
            modelContext.delete(category)
            try? modelContext.save()
        }
    }
}
