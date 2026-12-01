import Foundation

enum DataExporter {
    struct ExportBundle: Codable {
        let exportedAt: Date
        let currency: String
        let expenses: [ExpenseDTO]
        let income: [IncomeDTO]
    }

    struct ExpenseDTO: Codable {
        let id: UUID
        let date: Date
        let amount: Double
        let merchant: String
        let category: String
        let cardName: String?
        let isFromApplePay: Bool
        let note: String
    }

    struct IncomeDTO: Codable {
        let id: UUID
        let date: Date
        let amount: Double
        let source: String
        let accountLabel: String
        let note: String
    }

    static func makeCSV(expenses: [Expense], income: [IncomeEntry]) -> String {
        let iso = ISO8601DateFormatter()
        var lines: [String] = [
            "Type,Date,Amount,MerchantOrSource,CategoryOrAccount,Card,ApplePay,Note"
        ]

        for item in expenses.sorted(by: { $0.date > $1.date }) {
            let row = [
                "Expense",
                iso.string(from: item.date),
                String(format: "%.2f", item.amount),
                escapeCSV(item.merchant),
                escapeCSV(item.category?.name ?? "Other"),
                escapeCSV(item.displayCardName ?? ""),
                item.isFromApplePay ? "true" : "false",
                escapeCSV(item.note)
            ].joined(separator: ",")
            lines.append(row)
        }

        for entry in income.sorted(by: { $0.date > $1.date }) {
            let row = [
                "Income",
                iso.string(from: entry.date),
                String(format: "%.2f", entry.amount),
                escapeCSV(entry.source),
                escapeCSV(entry.displayAccountName),
                "",
                "false",
                escapeCSV(entry.note)
            ].joined(separator: ",")
            lines.append(row)
        }

        return lines.joined(separator: "\n")
    }

    static func makeJSON(expenses: [Expense], income: [IncomeEntry]) -> Data? {
        let bundle = ExportBundle(
            exportedAt: .now,
            currency: CurrencyFormatter.currentCurrencyCode,
            expenses: expenses.map {
                ExpenseDTO(
                    id: $0.id,
                    date: $0.date,
                    amount: $0.amount,
                    merchant: $0.merchant,
                    category: $0.category?.name ?? "Other",
                    cardName: $0.displayCardName,
                    isFromApplePay: $0.isFromApplePay,
                    note: $0.note
                )
            },
            income: income.map {
                IncomeDTO(
                    id: $0.id,
                    date: $0.date,
                    amount: $0.amount,
                    source: $0.source,
                    accountLabel: $0.displayAccountName,
                    note: $0.note
                )
            }
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try? encoder.encode(bundle)
    }

    static func writeTempFile(data: Data, filename: String) -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    private static func escapeCSV(_ value: String) -> String {
        let needsQuotes = value.contains(",") || value.contains("\"") || value.contains("\n")
        guard needsQuotes else { return value }
        let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
        return "\"\(escaped)\""
    }
}
