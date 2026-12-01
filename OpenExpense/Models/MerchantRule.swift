import Foundation
import SwiftData

/// Maps a merchant keyword (lowercased) to a category name for instant Apple Pay auto-categorization.
@Model
final class MerchantRule {
    var id: UUID
    var keyword: String
    var categoryName: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        keyword: String,
        categoryName: String,
        createdAt: Date = .now
    ) {
        self.id = id
        self.keyword = keyword.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        self.categoryName = categoryName
        self.createdAt = createdAt
    }
}
