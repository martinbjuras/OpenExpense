import Foundation
import SwiftData

@MainActor
enum Persistence {
    static let schema = Schema([
        Expense.self,
        Category.self,
        Card.self,
        IncomeEntry.self,
        MerchantRule.self,
        RecurringExpense.self,
        BankParseRule.self
    ])

    static let sharedContainer: ModelContainer = {
        let config = ModelConfiguration(
            "OpenExpense",
            schema: schema,
            isStoredInMemoryOnly: false
        )
        do {
            let container = try ModelContainer(for: schema, configurations: [config])
            seedDefaultsIfNeeded(context: container.mainContext)
            return container
        } catch {
            fatalError("Failed to create OpenExpense ModelContainer: \(error)")
        }
    }()

    static let defaultCategories: [(name: String, icon: String, hex: String)] = [
        ("Food", "fork.knife", "F59E0B"),
        ("Coffee", "cup.and.saucer.fill", "D97706"),
        ("Groceries", "basket.fill", "10B981"),
        ("Transport", "car.fill", "3B82F6"),
        ("Shopping", "bag.fill", "EC4899"),
        ("Bills", "bolt.fill", "8B5CF6"),
        ("Entertainment", "play.fill", "EF4444"),
        ("Health", "heart.fill", "14B8A6"),
        ("Other", "ellipsis.circle.fill", "71717A")
    ]

    static func seedDefaultsIfNeeded(context: ModelContext) {
        let descriptor = FetchDescriptor<Category>()
        let existingCount = (try? context.fetchCount(descriptor)) ?? 0
        guard existingCount == 0 else { return }

        for (index, item) in defaultCategories.enumerated() {
            let category = Category(
                name: item.name,
                icon: item.icon,
                colorHex: item.hex,
                sortOrder: index,
                isDefault: true
            )
            context.insert(category)
        }

        try? context.save()
    }
}
