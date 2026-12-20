import Foundation

/// Offline-first currency conversion service with automatic daily public rate refreshes.
/// Uses no API keys and sends zero user data.
enum ExchangeRateService {
    private static let cachedRatesKey = "cachedExchangeRatesUSD"
    private static let lastUpdatedKey = "cachedExchangeRatesUpdatedAt"

    /// Approximate fallback rates relative to 1 USD so conversion works even offline or on airplane mode.
    static let fallbackRatesPerUSD: [String: Double] = [
        // Major
        "USD": 1.0,
        "EUR": 0.92,
        "GBP": 0.79,
        // Middle East & North Africa
        "EGP": 49.5,
        "QAR": 3.64,
        "AED": 3.67,
        "SAR": 3.75,
        "KWD": 0.31,
        "BHD": 0.376,
        "OMR": 0.385,
        "JOD": 0.709,
        "LBP": 89500.0,
        "MAD": 9.9,
        "TND": 3.12,
        "DZD": 134.0,
        "IQD": 1310.0,
        "ILS": 3.65,
        "TRY": 34.2,
        // Americas
        "CAD": 1.38,
        "MXN": 20.0,
        "BRL": 5.75,
        "ARS": 1000.0,
        "CLP": 960.0,
        "COP": 4300.0,
        "PEN": 3.75,
        "UYU": 42.0,
        "DOP": 60.0,
        "CRC": 510.0,
        // Europe
        "CHF": 0.88,
        "SEK": 10.65,
        "NOK": 10.95,
        "DKK": 6.88,
        "PLN": 4.02,
        "CZK": 23.5,
        "HUF": 375.0,
        "RON": 4.6,
        "BGN": 1.80,
        "ISK": 138.0,
        "RSD": 108.0,
        "UAH": 41.3,
        "GEL": 2.75,
        // Asia-Pacific
        "AUD": 1.53,
        "NZD": 1.67,
        "JPY": 152.0,
        "CNY": 7.25,
        "HKD": 7.78,
        "TWD": 32.3,
        "KRW": 1380.0,
        "SGD": 1.34,
        "MYR": 4.42,
        "THB": 34.5,
        "IDR": 15800.0,
        "PHP": 58.5,
        "VND": 25400.0,
        "INR": 84.0,
        "PKR": 278.0,
        "BDT": 119.5,
        "LKR": 295.0,
        // Africa
        "ZAR": 18.0,
        "NGN": 1650.0,
        "KES": 129.0,
        "GHS": 15.8,
        "ETB": 125.0,
        "TZS": 2650.0,
        "UGX": 3700.0,
        "MUR": 46.5,
        "XOF": 605.0,
        "XAF": 605.0
    ]

    /// ISO codes that are also common English words — only matched when adjacent to an amount.
    private static let ambiguousEnglishWordCodes: Set<String> = [
        "ALL", "BAM", "BOB", "CUP", "GEL", "MAD", "MOP", "NAD", "PAB", "PEN", "SOS", "TOP", "TRY"
    ]

    static var ratesPerUSD: [String: Double] {
        if let saved = UserDefaults.standard.dictionary(forKey: cachedRatesKey) as? [String: Double],
           !saved.isEmpty {
            return saved
        }
        return fallbackRatesPerUSD
    }

    static var lastUpdated: Date? {
        UserDefaults.standard.object(forKey: lastUpdatedKey) as? Date
    }

    /// Converts `amount` from `sourceCode` to `targetCode` using cached or fallback rates.
    static func convert(_ amount: Double, from sourceCode: String, to targetCode: String) -> Double {
        let src = sourceCode.uppercased()
        let dst = targetCode.uppercased()
        guard src != dst else { return amount }

        let rates = ratesPerUSD
        guard let srcPerUSD = rates[src] ?? fallbackRatesPerUSD[src],
              let dstPerUSD = rates[dst] ?? fallbackRatesPerUSD[dst],
              srcPerUSD > 0 else {
            return amount
        }

        let usdValue = amount / srcPerUSD
        return (usdValue * dstPerUSD * 100).rounded() / 100
    }

    /// Detects an ISO currency code from a formatted amount string or bank SMS (e.g. "€12.50", "EGP 250.00", "E£250", "QAR 45.00").
    static func detectCurrencyCode(from raw: String, homeCurrency: String = CurrencyFormatter.currentCurrencyCode) -> String? {
        let upper = raw.uppercased()
        let allKnownCodes = Set(fallbackRatesPerUSD.keys).union(ratesPerUSD.keys)

        // 1. Check 3-letter ISO code directly adjacent to a number (e.g. "EGP 250.00", "250.00 EGP", "TRY 100")
        // This safely supports all 160+ ISO codes without false positives on English words in bank SMS.
        let adjacentPatterns = [
            #"(?<![A-Z])([A-Z]{3})\s*[0-9]"#,
            #"[0-9]\s*([A-Z]{3})(?![A-Z])"#
        ]
        for pattern in adjacentPatterns {
            if let regex = try? NSRegularExpression(pattern: pattern) {
                let range = NSRange(upper.startIndex..<upper.endIndex, in: upper)
                let matches = regex.matches(in: upper, range: range)
                for match in matches {
                    if let r = Range(match.range(at: 1), in: upper) {
                        let candidate = String(upper[r])
                        if allKnownCodes.contains(candidate) {
                            return candidate
                        }
                    }
                }
            }
        }

        // 2. Check unambiguous 3-letter ISO codes anywhere (word-bounded)
        let unambiguousCodes = fallbackRatesPerUSD.keys
            .filter { !ambiguousEnglishWordCodes.contains($0) }
            .sorted()
        for code in unambiguousCodes {
            if upper.range(of: "\\b\(code)\\b", options: .regularExpression) != nil {
                return code
            }
        }

        // 3. Check specific multi-char and regional symbols BEFORE single-char symbols (e.g. E£ before £)
        if upper.contains("E£") || upper.contains("£E") || raw.contains("ج.م") ||
            upper.range(of: #"(?:^|[\s0-9])L\.?E\.?(?:[\s0-9\.]|$)"#, options: .regularExpression) != nil {
            return "EGP"
        }
        if upper.contains("L£") || raw.contains("ل.ل") { return "LBP" }

        if raw.contains("CA$") { return "CAD" }
        if raw.contains("A$") { return "AUD" }
        if raw.contains("NZ$") { return "NZD" }
        if raw.contains("HK$") { return "HKD" }
        if raw.contains("NT$") { return "TWD" }
        if raw.contains("RD$") { return "DOP" }
        if raw.contains("AR$") { return "ARS" }
        if raw.contains("CL$") { return "CLP" }
        if raw.contains("CO$") { return "COP" }
        if raw.contains("S$") { return "SGD" }
        if raw.contains("MX$") { return "MXN" }
        if raw.contains("R$") { return "BRL" }
        if raw.contains("US$") { return "USD" }
        if raw.contains("CN¥") || upper.contains("RMB") || raw.contains("元") { return "CNY" }
        if raw.contains("JP¥") { return "JPY" }

        if raw.contains("QR") || raw.contains("ر.ق") { return "QAR" }
        if raw.contains("د.إ") { return "AED" }
        if raw.contains("﷼") || raw.contains("ر.س") { return "SAR" }
        if raw.contains("د.ك") || upper.range(of: #"\bKD\b"#, options: .regularExpression) != nil { return "KWD" }
        if raw.contains("د.ب") || upper.range(of: #"\bBD\b"#, options: .regularExpression) != nil { return "BHD" }
        if raw.contains("ر.ع") { return "OMR" }
        if raw.contains("د.أ") || upper.range(of: #"\bJD\b"#, options: .regularExpression) != nil { return "JOD" }
        if raw.contains("د.م") { return "MAD" }

        if raw.contains("€") { return "EUR" }
        if raw.contains("₹") { return "INR" }
        if raw.contains("₩") { return "KRW" }
        if raw.contains("₺") { return "TRY" }
        if raw.contains("฿") { return "THB" }
        if raw.contains("₪") { return "ILS" }
        if raw.contains("₱") { return "PHP" }
        if raw.contains("₫") { return "VND" }
        if raw.contains("₦") { return "NGN" }
        if raw.contains("₴") { return "UAH" }
        if raw.contains("৳") { return "BDT" }
        if raw.contains("₾") { return "GEL" }
        if raw.contains("₡") { return "CRC" }
        if raw.contains("₵") { return "GHS" }
        if raw.contains("zł") || raw.contains("ZŁ") { return "PLN" }
        if raw.contains("Kč") || raw.contains("KČ") { return "CZK" }
        if raw.contains("KSh") || upper.contains("KSH") { return "KES" }
        if raw.contains("S/") { return "PEN" }
        if upper.range(of: #"\bRM\s*[0-9]"#, options: .regularExpression) != nil { return "MYR" }
        if upper.range(of: #"\bRP\.?\s*[0-9]"#, options: .regularExpression) != nil { return "IDR" }
        if upper.range(of: #"[0-9]\s*FT\b"#, options: .regularExpression) != nil { return "HUF" }
        if upper.range(of: #"[0-9]\s*LEI\b"#, options: .regularExpression) != nil { return "RON" }

        if raw.contains("₨") || upper.range(of: #"\bRS\.?\s*[0-9]"#, options: .regularExpression) != nil {
            let rupeeCurrencies: Set<String> = ["INR", "PKR", "LKR", "MUR"]
            return rupeeCurrencies.contains(homeCurrency.uppercased()) ? homeCurrency.uppercased() : "INR"
        }
        if upper.range(of: #"\bKR\b"#, options: .regularExpression) != nil {
            let nordic: Set<String> = ["SEK", "NOK", "DKK", "ISK"]
            return nordic.contains(homeCurrency.uppercased()) ? homeCurrency.uppercased() : "SEK"
        }
        if raw.contains("£") {
            let poundCurrencies: Set<String> = ["GBP", "EGP", "LBP"]
            return poundCurrencies.contains(homeCurrency.uppercased()) ? homeCurrency.uppercased() : "GBP"
        }
        if raw.contains("¥") {
            let yenCurrencies: Set<String> = ["JPY", "CNY"]
            return yenCurrencies.contains(homeCurrency.uppercased()) ? homeCurrency.uppercased() : "JPY"
        }
        if raw.contains("$") {
            let dollarCurrencies: Set<String> = ["USD", "CAD", "AUD", "SGD", "HKD", "MXN", "NZD", "TWD", "ARS", "CLP", "COP", "UYU", "DOP"]
            return dollarCurrencies.contains(homeCurrency.uppercased()) ? homeCurrency.uppercased() : "USD"
        }

        return nil
    }

    /// Refreshes public exchange rates at most once every 24 hours.
    static func refreshRatesIfNeeded(force: Bool = false) async {
        if !force, let last = lastUpdated, Date().timeIntervalSince(last) < 86_400 {
            return
        }

        guard let url = URL(string: "https://open.er-api.com/v6/latest/USD") else { return }
        do {
            var request = URLRequest(url: url)
            request.timeoutInterval = 8
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else { return }

            struct RateResponse: Decodable {
                let rates: [String: Double]
            }
            let decoded = try JSONDecoder().decode(RateResponse.self, from: data)
            if !decoded.rates.isEmpty {
                UserDefaults.standard.set(decoded.rates, forKey: cachedRatesKey)
                UserDefaults.standard.set(Date(), forKey: lastUpdatedKey)
            }
        } catch {
            // Silently keep cached or fallback rates when offline
        }
    }
}
