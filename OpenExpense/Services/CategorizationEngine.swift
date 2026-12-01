import Foundation
import SwiftData

@MainActor
enum CategorizationEngine {
    /// Built-in fallback keyword map so common merchants categorize automatically out of the box.
    static let builtInKeywords: [(keywords: [String], category: String)] = [
        (["starbucks", "espresso", "coffee", "cafe", "roaster", "dunkin", "peet", "blue bottle", "costa", "joe & the juice", "waynes"], "Coffee"),
        (["uber", "lyft", "bolt", "taxi", "metro", "subway", "transit", "shell", "chevron", "exxon", "bp", "circle k", "parking", "easypark", "lime", "voi", "train", "airline", "sas", "delta", "united"], "Transport"),
        (["whole foods", "trader joe", "kroger", "safeway", "aldi", "lidl", "ica", "coop", "rema", "meny", "kiwi", "tesco", "sainsbury", "carrefour", "costco", "walmart", "grocery", "supermarket", "market"], "Groceries"),
        (["mcdonald", "chipotle", "sweetgreen", "burger", "pizza", "sushi", "ramen", "taco", "kfc", "wendy", "domino", "doordash", "ubereats", "deliveroo", "wolt", "foodora", "restaurant", "bistro", "bakery", "diner"], "Food"),
        (["amazon", "target", "ikea", "apple store", "zara", "h&m", "uniqlo", "nike", "adidas", "sephora", "best buy", "etsy", "ebay", "zalando", "asos", "hm.com"], "Shopping"),
        (["netflix", "spotify", "hulu", "disney", "cinema", "amc", "imax", "steam", "playstation", "nintendo", "xbox", "ticketmaster", "concert", "bowling", "arcade"], "Entertainment"),
        (["pharmacy", "cvs", "walgreens", "boots", "apotek", "clinic", "dental", "doctor", "hospital", "gym", "fitness", "equinox", "sats", "barry", "pilates"], "Health"),
        (["electric", "water", "internet", "comcast", "verizon", "at&t", "t-mobile", "telia", "telenor", "icloud", "openai", "insurance", "rent", "utility"], "Bills")
    ]

    /// Matches an incoming Apple Pay card/pass string against the user's configured Cards.
    static func matchCard(for rawCardName: String?, in context: ModelContext) -> Card? {
        guard let raw = rawCardName?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
              !raw.isEmpty else {
            return nil
        }

        let cards = (try? context.fetch(FetchDescriptor<Card>(sortBy: [SortDescriptor(\.sortOrder)]))) ?? []
        if let exact = cards.first(where: { $0.effectiveMatchKeyword == raw || $0.name.lowercased() == raw }) {
            return exact
        }
        return cards
            .filter { !$0.effectiveMatchKeyword.isEmpty && (raw.contains($0.effectiveMatchKeyword) || $0.effectiveMatchKeyword.contains(raw)) }
            .sorted { $0.effectiveMatchKeyword.count > $1.effectiveMatchKeyword.count }
            .first
    }

    /// Resolves the best matching Category for a given merchant name.
    /// Priority:
    /// 1. Explicit override (if provided)
    /// 2. User-learned `MerchantRule` (exact match, then longest keyword match)
    /// 3. Built-in merchant keyword dictionary
    /// 4. Card's default category (if a card is matched and has one configured)
    /// 5. Fallback to "Other" (or first available category)
    static func matchCategory(
        for merchant: String,
        override: String? = nil,
        card: Card? = nil,
        in context: ModelContext
    ) -> Category? {
        let categories = (try? context.fetch(FetchDescriptor<Category>(sortBy: [SortDescriptor(\.sortOrder)]))) ?? []
        guard !categories.isEmpty else { return nil }

        // 1. Explicit override
        if let override = override?.trimmingCharacters(in: .whitespacesAndNewlines), !override.isEmpty {
            if let match = categories.first(where: { $0.name.caseInsensitiveCompare(override) == .orderedSame }) {
                return match
            }
        }

        let normalized = merchant.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !normalized.isEmpty {
            // 2. Learned user rules
            let rules = (try? context.fetch(FetchDescriptor<MerchantRule>())) ?? []
            if let exact = rules.first(where: { $0.keyword == normalized }),
               let match = categories.first(where: { $0.name.caseInsensitiveCompare(exact.categoryName) == .orderedSame }) {
                return match
            }

            // Longest partial keyword match wins
            let matchingRules = rules
                .filter { !$0.keyword.isEmpty && normalized.contains($0.keyword) }
                .sorted { $0.keyword.count > $1.keyword.count }
            for rule in matchingRules {
                if let match = categories.first(where: { $0.name.caseInsensitiveCompare(rule.categoryName) == .orderedSame }) {
                    return match
                }
            }

            // 3. Built-in keyword map
            for entry in builtInKeywords {
                if entry.keywords.contains(where: { normalized.contains($0) }) {
                    if let match = categories.first(where: { $0.name.caseInsensitiveCompare(entry.category) == .orderedSame }) {
                        return match
                    }
                }
            }
        }

        // 4. Card default category fallback (e.g. Groceries Card -> Groceries)
        if let cardDefault = card?.defaultCategoryName.trimmingCharacters(in: .whitespacesAndNewlines),
           !cardDefault.isEmpty,
           let match = categories.first(where: { $0.name.caseInsensitiveCompare(cardDefault) == .orderedSame }) {
            return match
        }

        // 5. Fallback
        return categories.first(where: { $0.name.caseInsensitiveCompare("Other") == .orderedSame }) ?? categories.last
    }

    /// Saves or updates a learned merchant rule so future taps at the same merchant auto-categorize.
    static func learnRule(merchant: String, categoryName: String, in context: ModelContext) {
        let key = merchant.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !key.isEmpty else { return }

        let descriptor = FetchDescriptor<MerchantRule>(predicate: #Predicate { $0.keyword == key })
        if let existing = (try? context.fetch(descriptor))?.first {
            existing.categoryName = categoryName
        } else {
            context.insert(MerchantRule(keyword: key, categoryName: categoryName))
        }
        try? context.save()
    }

    /// Robustly parses formatted currency strings from iOS Shortcuts (e.g. "$12.50", "45,00 kr", "USD 19.99").
    static func parseAmount(from raw: String) -> Double? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        // Keep only digits, dots, commas
        let allowed = CharacterSet(charactersIn: "0123456789.,")
        let filtered = String(trimmed.unicodeScalars.filter { allowed.contains($0) })
        guard !filtered.isEmpty else { return nil }

        // Handle European decimal comma vs US thousands comma
        let normalized: String
        if filtered.contains(",") && filtered.contains(".") {
            // Determine which separator appears last (decimal separator)
            if let lastComma = filtered.lastIndex(of: ","), let lastDot = filtered.lastIndex(of: ".") {
                if lastComma > lastDot {
                    // e.g. 1.234,56 -> 1234.56
                    normalized = filtered.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
                } else {
                    // e.g. 1,234.56 -> 1234.56
                    normalized = filtered.replacingOccurrences(of: ",", with: "")
                }
            } else {
                normalized = filtered
            }
        } else if filtered.contains(",") {
            let parts = filtered.split(separator: ",")
            if parts.count == 2 && parts[1].count <= 2 {
                // e.g. 45,50 -> 45.50
                normalized = filtered.replacingOccurrences(of: ",", with: ".")
            } else {
                // e.g. 1,200 -> 1200
                normalized = filtered.replacingOccurrences(of: ",", with: "")
            }
        } else {
            normalized = filtered
        }

        return Double(normalized)
    }
}
