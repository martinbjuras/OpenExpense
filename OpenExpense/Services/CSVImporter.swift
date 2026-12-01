import Foundation
import SwiftData

@MainActor
enum CSVImporter {
    struct ImportResult {
        let importedCount: Int
        let skippedCount: Int
    }

    /// Imports transactions from Apple Card / Apple Wallet CSV exports or standard bank CSVs.
    /// Automatically detects columns (Date, Merchant/Description, Amount, Category, Card).
    static func importCSV(from url: URL, in context: ModelContext) throws -> ImportResult {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed { url.stopAccessingSecurityScopedResource() }
        }

        let content = try String(contentsOf: url, encoding: .utf8)
        let lines = content
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        guard lines.count > 1 else {
            return ImportResult(importedCount: 0, skippedCount: 0)
        }

        let headers = parseCSVRow(lines[0]).map { $0.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) }

        let dateIdx = headers.firstIndex(where: { $0.contains("date") })
        let merchantIdx = headers.firstIndex(where: { $0.contains("merchant") || $0.contains("description") || $0.contains("name") || $0.contains("title") })
        let amountIdx = headers.firstIndex(where: { $0.contains("amount") || $0.contains("value") || $0.contains("total") })
        let categoryIdx = headers.firstIndex(where: { $0.contains("category") })
        let cardIdx = headers.firstIndex(where: { $0.contains("card") || $0.contains("account") })
        let typeIdx = headers.firstIndex(where: { $0 == "type" })

        guard let amountIdx else {
            return ImportResult(importedCount: 0, skippedCount: lines.count - 1)
        }

        var imported = 0
        var skipped = 0

        for line in lines.dropFirst() {
            let cols = parseCSVRow(line)
            guard amountIdx < cols.count else {
                skipped += 1
                continue
            }

            let rawAmount = cols[amountIdx]
            guard let parsedAmount = CategorizationEngine.parseAmount(from: rawAmount), parsedAmount > 0 else {
                skipped += 1
                continue
            }

            // Skip Apple Card payment/credit rows if Type explicitly says Payment
            if let typeIdx, typeIdx < cols.count {
                let rowType = cols[typeIdx].lowercased()
                if rowType == "payment" || rowType == "credit" {
                    skipped += 1
                    continue
                }
            }

            let rawMerchant = (merchantIdx != nil && merchantIdx! < cols.count) ? cols[merchantIdx!] : "Imported Purchase"
            let merchant = rawMerchant.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Imported Purchase" : rawMerchant.trimmingCharacters(in: .whitespacesAndNewlines)

            let date: Date
            if let dateIdx, dateIdx < cols.count, let parsedDate = parseDate(cols[dateIdx]) {
                date = parsedDate
            } else {
                date = .now
            }

            let rawCard = (cardIdx != nil && cardIdx! < cols.count) ? cols[cardIdx!].trimmingCharacters(in: .whitespacesAndNewlines) : nil
            if let rawCard, !rawCard.isEmpty {
                ApplePayCardStore.record(rawCard)
            }
            let matchedCard = CategorizationEngine.matchCard(for: rawCard, in: context)

            let rawCategory = (categoryIdx != nil && categoryIdx! < cols.count) ? cols[categoryIdx!] : nil
            let category = CategorizationEngine.matchCategory(
                for: merchant,
                override: rawCategory,
                card: matchedCard,
                in: context
            )

            let expense = Expense(
                amount: parsedAmount,
                merchant: merchant,
                date: date,
                note: "Imported CSV",
                cardName: rawCard,
                isFromApplePay: true,
                isRecurring: false,
                category: category,
                card: matchedCard
            )
            context.insert(expense)
            imported += 1
        }

        try context.save()
        return ImportResult(importedCount: imported, skippedCount: skipped)
    }

    private static func parseCSVRow(_ line: String) -> [String] {
        var result: [String] = []
        var current = ""
        var inQuotes = false
        var iterator = line.makeIterator()

        while let ch = iterator.next() {
            if ch == "\"" {
                inQuotes.toggle()
            } else if ch == "," && !inQuotes {
                result.append(current)
                current = ""
            } else {
                current.append(ch)
            }
        }
        result.append(current)
        return result
    }

    private static func parseDate(_ raw: String) -> Date? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let iso = ISO8601DateFormatter().date(from: trimmed) {
            return iso
        }
        let formats = ["MM/dd/yyyy", "yyyy-MM-dd", "dd/MM/yyyy", "MMM d, yyyy", "yyyy/MM/dd", "MM-dd-yyyy"]
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        for fmt in formats {
            formatter.dateFormat = fmt
            if let date = formatter.date(from: trimmed) {
                return date
            }
        }
        return nil
    }
}
