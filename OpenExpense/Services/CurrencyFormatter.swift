import Foundation

enum CurrencyFormatter {
    static let currencyKey = "selectedCurrencyCode"

    static var currentCurrencyCode: String {
        let saved = UserDefaults.standard.string(forKey: currencyKey)
        if let saved, !saved.isEmpty {
            return saved
        }
        return Locale.current.currency?.identifier ?? "USD"
    }

    static func symbol(for currencyCode: String) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode
        return formatter.currencySymbol ?? currencyCode
    }

    static var currentSymbol: String {
        symbol(for: currentCurrencyCode)
    }

    static func format(_ amount: Double, currencyCode: String? = nil, showSign: Bool = false) -> String {
        let code = (currencyCode?.isEmpty == false ? currencyCode! : currentCurrencyCode)
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = code
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2

        let formatted = formatter.string(from: NSNumber(value: abs(amount))) ?? String(format: "%.2f", abs(amount))
        if showSign {
            if amount > 0 { return "+\(formatted)" }
            if amount < 0 { return "-\(formatted)" }
        } else if amount < 0 {
            return "-\(formatted)"
        }
        return formatted
    }

    static let commonCurrencies: [(code: String, name: String)] = [
        ("USD", "USD ($)"),
        ("EUR", "EUR (€)"),
        ("GBP", "GBP (£)"),
        ("QAR", "QAR (QR)"),
        ("AED", "AED (د.إ)"),
        ("SAR", "SAR (﷼)"),
        ("KWD", "KWD (KD)"),
        ("BHD", "BHD (BD)"),
        ("OMR", "OMR"),
        ("CAD", "CAD (CA$)"),
        ("AUD", "AUD (A$)"),
        ("NZD", "NZD (NZ$)"),
        ("CHF", "CHF"),
        ("SEK", "SEK (kr)"),
        ("NOK", "NOK (kr)"),
        ("DKK", "DKK (kr)"),
        ("JPY", "JPY (¥)"),
        ("KRW", "KRW (₩)"),
        ("SGD", "SGD (S$)"),
        ("HKD", "HKD (HK$)"),
        ("INR", "INR (₹)"),
        ("THB", "THB (฿)"),
        ("TRY", "TRY (₺)"),
        ("BRL", "BRL (R$)"),
        ("MXN", "MXN (MX$)"),
        ("PLN", "PLN (zł)"),
        ("ZAR", "ZAR (R)")
    ]
}
