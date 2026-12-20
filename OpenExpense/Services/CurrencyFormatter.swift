import Foundation

enum CurrencyFormatter {
    static let currencyKey = "selectedCurrencyCode"

    static func effectiveCode(for rawSelection: String) -> String {
        let trimmed = rawSelection.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            return trimmed.uppercased()
        }
        return (Locale.current.currency?.identifier ?? "USD").uppercased()
    }

    static var currentCurrencyCode: String {
        let saved = UserDefaults.standard.string(forKey: currencyKey) ?? ""
        return effectiveCode(for: saved)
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
        // Major
        ("USD", "USD ($)"),
        ("EUR", "EUR (€)"),
        ("GBP", "GBP (£)"),
        // Middle East & North Africa
        ("EGP", "EGP (E£)"),
        ("QAR", "QAR (QR)"),
        ("AED", "AED (د.إ)"),
        ("SAR", "SAR (﷼)"),
        ("KWD", "KWD (KD)"),
        ("BHD", "BHD (BD)"),
        ("OMR", "OMR (ر.ع)"),
        ("JOD", "JOD (JD)"),
        ("LBP", "LBP (L£)"),
        ("MAD", "MAD (د.م)"),
        ("TND", "TND (DT)"),
        ("DZD", "DZD (DA)"),
        ("IQD", "IQD"),
        ("ILS", "ILS (₪)"),
        ("TRY", "TRY (₺)"),
        // Americas
        ("CAD", "CAD (CA$)"),
        ("MXN", "MXN (MX$)"),
        ("BRL", "BRL (R$)"),
        ("ARS", "ARS (AR$)"),
        ("CLP", "CLP (CL$)"),
        ("COP", "COP (CO$)"),
        ("PEN", "PEN (S/)"),
        ("UYU", "UYU ($U)"),
        ("DOP", "DOP (RD$)"),
        ("CRC", "CRC (₡)"),
        // Europe
        ("CHF", "CHF"),
        ("SEK", "SEK (kr)"),
        ("NOK", "NOK (kr)"),
        ("DKK", "DKK (kr)"),
        ("PLN", "PLN (zł)"),
        ("CZK", "CZK (Kč)"),
        ("HUF", "HUF (Ft)"),
        ("RON", "RON (lei)"),
        ("BGN", "BGN (лв)"),
        ("ISK", "ISK (kr)"),
        ("RSD", "RSD"),
        ("UAH", "UAH (₴)"),
        ("GEL", "GEL (₾)"),
        // Asia-Pacific
        ("AUD", "AUD (A$)"),
        ("NZD", "NZD (NZ$)"),
        ("JPY", "JPY (¥)"),
        ("CNY", "CNY (CN¥)"),
        ("HKD", "HKD (HK$)"),
        ("TWD", "TWD (NT$)"),
        ("KRW", "KRW (₩)"),
        ("SGD", "SGD (S$)"),
        ("MYR", "MYR (RM)"),
        ("THB", "THB (฿)"),
        ("IDR", "IDR (Rp)"),
        ("PHP", "PHP (₱)"),
        ("VND", "VND (₫)"),
        ("INR", "INR (₹)"),
        ("PKR", "PKR (Rs)"),
        ("BDT", "BDT (৳)"),
        ("LKR", "LKR (Rs)"),
        // Africa
        ("ZAR", "ZAR (R)"),
        ("NGN", "NGN (₦)"),
        ("KES", "KES (KSh)"),
        ("GHS", "GHS (₵)"),
        ("ETB", "ETB (Br)"),
        ("TZS", "TZS"),
        ("UGX", "UGX"),
        ("MUR", "MUR (Rs)"),
        ("XOF", "XOF (CFA)"),
        ("XAF", "XAF (FCFA)")
    ]

    /// Returns `commonCurrencies`, appending `extraCode` if it is a valid ISO code not already listed.
    static func pickerCurrencies(including extraCode: String? = nil) -> [(code: String, name: String)] {
        guard let raw = extraCode?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(),
              !raw.isEmpty,
              !commonCurrencies.contains(where: { $0.code == raw }) else {
            return commonCurrencies
        }
        let sym = symbol(for: raw)
        let label = sym == raw ? raw : "\(raw) (\(sym))"
        return commonCurrencies + [(raw, label)]
    }
}
