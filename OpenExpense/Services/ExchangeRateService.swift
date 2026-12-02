import Foundation

/// Offline-first currency conversion service with automatic daily public rate refreshes.
/// Uses no API keys and sends zero user data.
enum ExchangeRateService {
    private static let cachedRatesKey = "cachedExchangeRatesUSD"
    private static let lastUpdatedKey = "cachedExchangeRatesUpdatedAt"

    /// Approximate fallback rates relative to 1 USD so conversion works even offline or on airplane mode.
    static let fallbackRatesPerUSD: [String: Double] = [
        "USD": 1.0,
        "EUR": 0.92,
        "GBP": 0.79,
        "QAR": 3.64,
        "AED": 3.67,
        "SAR": 3.75,
        "KWD": 0.31,
        "BHD": 0.376,
        "OMR": 0.385,
        "CAD": 1.38,
        "AUD": 1.53,
        "NZD": 1.67,
        "CHF": 0.88,
        "SEK": 10.65,
        "NOK": 10.95,
        "DKK": 6.88,
        "JPY": 152.0,
        "KRW": 1380.0,
        "SGD": 1.34,
        "HKD": 7.78,
        "INR": 84.0,
        "THB": 34.5,
        "TRY": 34.2,
        "BRL": 5.75,
        "MXN": 20.0,
        "PLN": 4.02,
        "ZAR": 18.0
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

    /// Detects an ISO currency code from a formatted amount string or bank SMS (e.g. "€12.50", "QAR 45.00", "£8.20").
    static func detectCurrencyCode(from raw: String, homeCurrency: String = CurrencyFormatter.currentCurrencyCode) -> String? {
        let upper = raw.uppercased()

        // 1. Check explicit 3-letter ISO codes first (word-bounded)
        let knownCodes = Array(fallbackRatesPerUSD.keys).sorted { $0.count > $1.count }
        for code in knownCodes {
            if upper.range(of: "\\b\(code)\\b", options: .regularExpression) != nil {
                return code
            }
        }

        // 2. Check currency symbols (most specific multi-char prefixes first)
        if raw.contains("€") { return "EUR" }
        if raw.contains("£") { return "GBP" }
        if raw.contains("¥") { return "JPY" }
        if raw.contains("₹") { return "INR" }
        if raw.contains("₩") { return "KRW" }
        if raw.contains("₺") { return "TRY" }
        if raw.contains("฿") { return "THB" }
        if raw.contains("zł") || raw.contains("ZŁ") { return "PLN" }
        if raw.contains("CA$") { return "CAD" }
        if raw.contains("A$") { return "AUD" }
        if raw.contains("NZ$") { return "NZD" }
        if raw.contains("HK$") { return "HKD" }
        if raw.contains("S$") { return "SGD" }
        if raw.contains("MX$") { return "MXN" }
        if raw.contains("R$") { return "BRL" }
        if raw.contains("QR") || raw.contains("ر.ق") { return "QAR" }
        if raw.contains("د.إ") { return "AED" }
        if raw.contains("﷼") { return "SAR" }
        if upper.range(of: #"\bKD\b"#, options: .regularExpression) != nil { return "KWD" }
        if upper.range(of: #"\bBD\b"#, options: .regularExpression) != nil { return "BHD" }
        if upper.range(of: #"\bKR\b"#, options: .regularExpression) != nil {
            let nordic: Set<String> = ["SEK", "NOK", "DKK"]
            return nordic.contains(homeCurrency.uppercased()) ? homeCurrency.uppercased() : "SEK"
        }
        if raw.contains("$") {
            // Respect home currency if it already uses "$" (USD, CAD, AUD, SGD, HKD, MXN, NZD)
            let dollarCurrencies: Set<String> = ["USD", "CAD", "AUD", "SGD", "HKD", "MXN", "NZD"]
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
