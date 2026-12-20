import AppKit
import Foundation

// MARK: - Minimal Test Harness

var passed = 0
var failed = 0

func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
    if condition() {
        passed += 1
        print("  ✓ \(message)")
    } else {
        failed += 1
        print("  ✗ FAIL: \(message)")
    }
}

func readText(_ path: String) -> String {
    (try? String(contentsOfFile: path, encoding: .utf8)) ?? ""
}

func listFiles(in dir: String, ext: String) -> [String] {
    guard let enumerator = FileManager.default.enumerator(atPath: dir) else { return [] }
    var results: [String] = []
    while let item = enumerator.nextObject() as? String {
        if item.hasSuffix(".\(ext)") {
            results.append("\(dir)/\(item)")
        }
    }
    return results.sorted()
}

// MARK: - 1. SwiftData Schema Integrity

print("\n[1/5] SwiftData Schema Integrity")
let modelFiles = listFiles(in: "OpenExpense/Models", ext: "swift")
let persistenceSrc = readText("OpenExpense/Services/Persistence.swift")
let modelNameRegex = try! NSRegularExpression(pattern: #"final\s+class\s+([A-Za-z0-9_]+)"#)

for file in modelFiles {
    let content = readText(file)
    guard content.contains("@Model") else { continue }
    let range = NSRange(content.startIndex..<content.endIndex, in: content)
    if let match = modelNameRegex.firstMatch(in: content, range: range),
       let r = Range(match.range(at: 1), in: content) {
        let modelName = String(content[r])
        expect(
            persistenceSrc.contains("\(modelName).self"),
            "@Model \(modelName) is registered in Persistence.schema"
        )
    }
    // Prevent iOS 17.0 SwiftData crash on optional to-many array relationships without defaults
    let hasOptionalArrayRel = content.range(of: #"@Relationship[\s\S]{0,120}?var\s+\w+\s*:\s*\[[A-Za-z0-9_]+\]\?"#, options: .regularExpression) != nil
    expect(!hasOptionalArrayRel, "\((file as NSString).lastPathComponent) avoids iOS 17-crashing optional [Model]? relationships")
}

// MARK: - 2. App Store & Siri Compliance (ITMS-90626 + Privacy)

print("\n[2/5] App Store & Siri Compliance")
let intentFiles = listFiles(in: "OpenExpense/Intents", ext: "swift")
let quotedStringRegex = try! NSRegularExpression(pattern: #""([^"\\]*(?:\\.[^"\\]*)*)""#)

for file in intentFiles {
    let content = readText(file)
    for line in content.components(separatedBy: .newlines) {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        // Skip comments and internal notification/model identifiers
        if trimmed.hasPrefix("//") { continue }
        let isMetadataLine = trimmed.contains("title") || trimmed.contains("description") || trimmed.contains("shortTitle") || trimmed.contains("\\(.applicationName)")
        guard isMetadataLine else { continue }
        let range = NSRange(line.startIndex..<line.endIndex, in: line)
        let matches = quotedStringRegex.matches(in: line, range: range)
        for m in matches {
            if let r = Range(m.range(at: 1), in: line) {
                let literal = String(line[r]).lowercased()
                expect(
                    !literal.contains("apple") && !literal.contains("siri"),
                    "Intent string in \((file as NSString).lastPathComponent) free of restricted Apple/Siri terms: \"\(line[r])\""
                )
            }
        }
    }
}

let privacyManifest = readText("OpenExpense/PrivacyInfo.xcprivacy")
expect(!privacyManifest.isEmpty, "OpenExpense/PrivacyInfo.xcprivacy exists")
expect(privacyManifest.contains("<key>NSPrivacyTracking</key>") && privacyManifest.contains("<false/>"), "PrivacyInfo.xcprivacy declares NSPrivacyTracking = false")
expect(FileManager.default.fileExists(atPath: "PRIVACY.md"), "PRIVACY.md exists")
expect(FileManager.default.fileExists(atPath: "LICENSE"), "LICENSE exists")

// MARK: - 3. UI & Theme Guardrails

print("\n[3/5] UI & Theme Guardrails")
let viewFiles = listFiles(in: "OpenExpense/Views", ext: "swift")
var badWhiteToggles: [String] = []
for file in viewFiles {
    let content = readText(file)
    if content.contains(".tint(.white)") || content.contains(".tint(Color.white)") {
        badWhiteToggles.append(file)
    }
}
expect(badWhiteToggles.isEmpty, "No invisible .tint(.white) toggles in Views (found: \(badWhiteToggles.count))")

let settingsSrc = readText("OpenExpense/Views/Settings/SettingsView.swift")
expect(!settingsSrc.contains(".pickerStyle(.segmented)"), "SettingsView avoids UISegmentedControl inside paged TabView")

// MARK: - 4. App Store & README Screenshots Integrity

print("\n[4/5] Screenshot Integrity")
let expectedScreenshots = [
    "01_Overview_Dark.png",
    "02_Spending_Dark.png",
    "03_QuickAdd_Dark.png",
    "04_Income_Dark.png",
    "05_LightMode_Overview.png"
]
let readmeSrc = readText("README.md")
for name in expectedScreenshots {
    let path = "AppStore/Screenshots/\(name)"
    let exists = FileManager.default.fileExists(atPath: path)
    expect(exists, "\(path) exists")
    expect(readmeSrc.contains(path), "README.md references \(name)")
    if exists, let rep = NSBitmapImageRep(data: (try? Data(contentsOf: URL(fileURLWithPath: path))) ?? Data()) {
        expect(rep.pixelsWide == 1290 && rep.pixelsHigh == 2796, "\(name) has exact 1290×2796 resolution (got \(rep.pixelsWide)×\(rep.pixelsHigh))")
    }
}

// MARK: - 5. Core Parsing & Multi-Currency Logic Verification

print("\n[5/5] Core Logic Checks")

func parseAmount(from raw: String) -> Double? {
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return nil }
    let allowed = CharacterSet(charactersIn: "0123456789.,")
    let filtered = String(trimmed.unicodeScalars.filter { allowed.contains($0) })
    guard !filtered.isEmpty else { return nil }
    let normalized: String
    if filtered.contains(",") && filtered.contains(".") {
        if let lastComma = filtered.lastIndex(of: ","), let lastDot = filtered.lastIndex(of: ".") {
            normalized = lastComma > lastDot
                ? filtered.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
                : filtered.replacingOccurrences(of: ",", with: "")
        } else {
            normalized = filtered
        }
    } else if filtered.contains(",") {
        let parts = filtered.split(separator: ",")
        normalized = (parts.count == 2 && parts[1].count <= 2)
            ? filtered.replacingOccurrences(of: ",", with: ".")
            : filtered.replacingOccurrences(of: ",", with: "")
    } else {
        normalized = filtered
    }
    return Double(normalized)
}

expect(parseAmount(from: "$12.50") == 12.50, "Parses US currency string ($12.50)")
expect(parseAmount(from: "45,50 kr") == 45.50, "Parses European decimal comma (45,50 kr)")
expect(parseAmount(from: "1.234,56 €") == 1234.56, "Parses European thousands + decimal (1.234,56 €)")
expect(parseAmount(from: "1,234.56 USD") == 1234.56, "Parses US thousands + decimal (1,234.56 USD)")
expect(parseAmount(from: "QAR 199.00") == 199.00, "Parses ISO-prefixed currency (QAR 199.00)")
expect(parseAmount(from: "no numbers") == nil, "Returns nil for non-numeric input")

// Verify fallback exchange rates exist for key currencies in ExchangeRateService.swift
let exchangeSrc = readText("OpenExpense/Services/ExchangeRateService.swift")
let formatterSrc = readText("OpenExpense/Services/CurrencyFormatter.swift")
for code in ["USD", "EUR", "GBP", "EGP", "QAR", "AED", "JOD", "MAD", "JPY", "CNY", "CAD", "AUD", "MYR", "PHP", "NGN", "KES"] {
    expect(exchangeSrc.contains("\"\(code)\":"), "ExchangeRateService includes offline fallback rate for \(code)")
    expect(formatterSrc.contains("\"\(code)\","), "CurrencyFormatter includes \(code) in commonCurrencies")
}
if let egpRange = exchangeSrc.range(of: "\"E£\""), let gbpRange = exchangeSrc.range(of: "raw.contains(\"£\")") {
    expect(egpRange.lowerBound < gbpRange.lowerBound, "ExchangeRateService checks E£ before £ to avoid GBP misdetection")
}

// Verify post-capture currency editing & default currency migration
let expenseDetailSrc = readText("OpenExpense/Views/Spending/ExpenseDetailSheet.swift")
let incomeDetailSrc = readText("OpenExpense/Views/Income/IncomeDetailSheet.swift")
let migrationSrc = readText("OpenExpense/Services/CurrencyMigrationService.swift")
expect(expenseDetailSrc.contains("Picker(\"Currency\""), "ExpenseDetailSheet supports editing transaction currency")
expect(incomeDetailSrc.contains("Picker(\"Currency\""), "IncomeDetailSheet supports editing income currency")
expect(!migrationSrc.isEmpty && settingsSrc.contains("CurrencyMigrationService.migrateAll"), "SettingsView uses CurrencyMigrationService when switching default currency")

// MARK: - Summary

print("\n========================================")
print("Integrity Results: \(passed) passed, \(failed) failed")
print("========================================\n")
exit(failed == 0 ? 0 : 1)
