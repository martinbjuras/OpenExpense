package com.openexpense.app.service

import com.openexpense.app.data.PreferencesManager
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import kotlin.math.round

/**
 * Offline-first currency conversion service with automatic daily public rate refreshes.
 * Uses no API keys and sends zero user data.
 */
object ExchangeRateService {
    val fallbackRatesPerUSD: Map<String, Double> = mapOf(
        // Major
        "USD" to 1.0,
        "EUR" to 0.92,
        "GBP" to 0.79,
        // Middle East & North Africa
        "EGP" to 49.5,
        "QAR" to 3.64,
        "AED" to 3.67,
        "SAR" to 3.75,
        "KWD" to 0.31,
        "BHD" to 0.376,
        "OMR" to 0.385,
        "JOD" to 0.709,
        "LBP" to 89500.0,
        "MAD" to 9.9,
        "TND" to 3.12,
        "DZD" to 134.0,
        "IQD" to 1310.0,
        "ILS" to 3.65,
        "TRY" to 34.2,
        // Americas
        "CAD" to 1.38,
        "MXN" to 20.0,
        "BRL" to 5.75,
        "ARS" to 1000.0,
        "CLP" to 960.0,
        "COP" to 4300.0,
        "PEN" to 3.75,
        "UYU" to 42.0,
        "DOP" to 60.0,
        "CRC" to 510.0,
        // Europe
        "CHF" to 0.88,
        "SEK" to 10.65,
        "NOK" to 10.95,
        "DKK" to 6.88,
        "PLN" to 4.02,
        "CZK" to 23.5,
        "HUF" to 375.0,
        "RON" to 4.6,
        "BGN" to 1.80,
        "ISK" to 138.0,
        "RSD" to 108.0,
        "UAH" to 41.3,
        "GEL" to 2.75,
        // Asia-Pacific
        "AUD" to 1.53,
        "NZD" to 1.67,
        "JPY" to 152.0,
        "CNY" to 7.25,
        "HKD" to 7.78,
        "TWD" to 32.3,
        "KRW" to 1380.0,
        "SGD" to 1.34,
        "MYR" to 4.42,
        "THB" to 34.5,
        "IDR" to 15800.0,
        "PHP" to 58.5,
        "VND" to 25400.0,
        "INR" to 84.0,
        "PKR" to 278.0,
        "BDT" to 119.5,
        "LKR" to 295.0,
        // Africa
        "ZAR" to 18.0,
        "NGN" to 1650.0,
        "KES" to 129.0,
        "GHS" to 15.8,
        "ETB" to 125.0,
        "TZS" to 2650.0,
        "UGX" to 3700.0,
        "MUR" to 46.5,
        "XOF" to 605.0,
        "XAF" to 605.0
    )

    private val ambiguousEnglishWordCodes = setOf(
        "ALL", "BAM", "BOB", "CUP", "GEL", "MAD", "MOP", "NAD", "PAB", "PEN", "SOS", "TOP", "TRY"
    )

    @Volatile
    private var cachedRates: Map<String, Double> = fallbackRatesPerUSD

    fun allKnownCurrencyCodes(): Set<String> = fallbackRatesPerUSD.keys + cachedRates.keys

    fun convert(amount: Double, fromCode: String, toCode: String): Double {
        val src = fromCode.uppercase()
        val dst = toCode.uppercase()
        if (src == dst) return amount

        val srcPerUsd = cachedRates[src] ?: fallbackRatesPerUSD[src] ?: return amount
        val dstPerUsd = cachedRates[dst] ?: fallbackRatesPerUSD[dst] ?: return amount
        if (srcPerUsd <= 0.0) return amount

        val usdValue = amount / srcPerUsd
        return round(usdValue * dstPerUsd * 100.0) / 100.0
    }

    fun detectCurrencyCode(raw: String, homeCurrency: String): String? {
        val upper = raw.uppercase()
        val allKnownCodes = allKnownCurrencyCodes()

        // 1. Check 3-letter ISO code directly adjacent to a number (e.g. "EGP 250.00", "250.00 EGP")
        val adjacentPatterns = listOf(
            Regex("""(?<![A-Z])([A-Z]{3})\s*[0-9]"""),
            Regex("""[0-9]\s*([A-Z]{3})(?![A-Z])""")
        )
        for (regex in adjacentPatterns) {
            for (match in regex.findAll(upper)) {
                val candidate = match.groupValues[1]
                if (candidate in allKnownCodes) {
                    return candidate
                }
            }
        }

        // 2. Check unambiguous 3-letter ISO codes anywhere (word-bounded)
        val unambiguousCodes = fallbackRatesPerUSD.keys
            .filter { it !in ambiguousEnglishWordCodes }
            .sorted()
        for (code in unambiguousCodes) {
            if (Regex("""\b$code\b""").containsMatchIn(upper)) {
                return code
            }
        }

        // 3. Specific multi-char & regional symbols BEFORE single-char symbols (e.g. E£ before £)
        if (upper.contains("E£") || upper.contains("£E") || raw.contains("ج.م") ||
            Regex("""(?:^|[\s0-9])L\.?E\.?(?:[\s0-9\.]|$)""").containsMatchIn(upper)
        ) {
            return "EGP"
        }
        if (upper.contains("L£") || raw.contains("ل.ل")) return "LBP"

        if (raw.contains("CA$")) return "CAD"
        if (raw.contains("A$")) return "AUD"
        if (raw.contains("NZ$")) return "NZD"
        if (raw.contains("HK$")) return "HKD"
        if (raw.contains("NT$")) return "TWD"
        if (raw.contains("RD$")) return "DOP"
        if (raw.contains("AR$")) return "ARS"
        if (raw.contains("CL$")) return "CLP"
        if (raw.contains("CO$")) return "COP"
        if (raw.contains("S$")) return "SGD"
        if (raw.contains("MX$")) return "MXN"
        if (raw.contains("R$")) return "BRL"
        if (raw.contains("US$")) return "USD"
        if (raw.contains("CN¥") || upper.contains("RMB") || raw.contains("元")) return "CNY"
        if (raw.contains("JP¥")) return "JPY"

        if (raw.contains("QR") || raw.contains("ر.ق")) return "QAR"
        if (raw.contains("د.إ")) return "AED"
        if (raw.contains("﷼") || raw.contains("ر.س")) return "SAR"
        if (raw.contains("د.ك") || Regex("""\bKD\b""").containsMatchIn(upper)) return "KWD"
        if (raw.contains("د.ب") || Regex("""\bBD\b""").containsMatchIn(upper)) return "BHD"
        if (raw.contains("ر.ع")) return "OMR"
        if (raw.contains("د.أ") || Regex("""\bJD\b""").containsMatchIn(upper)) return "JOD"
        if (raw.contains("د.م")) return "MAD"

        if (raw.contains("€")) return "EUR"
        if (raw.contains("₹")) return "INR"
        if (raw.contains("₩")) return "KRW"
        if (raw.contains("₺")) return "TRY"
        if (raw.contains("฿")) return "THB"
        if (raw.contains("₪")) return "ILS"
        if (raw.contains("₱")) return "PHP"
        if (raw.contains("₫")) return "VND"
        if (raw.contains("₦")) return "NGN"
        if (raw.contains("₴")) return "UAH"
        if (raw.contains("৳")) return "BDT"
        if (raw.contains("₾")) return "GEL"
        if (raw.contains("₡")) return "CRC"
        if (raw.contains("₵")) return "GHS"
        if (raw.contains("zł", ignoreCase = true)) return "PLN"
        if (raw.contains("Kč", ignoreCase = true)) return "CZK"
        if (raw.contains("KSh", ignoreCase = true)) return "KES"
        if (raw.contains("S/")) return "PEN"
        if (Regex("""\bRM\s*[0-9]""").containsMatchIn(upper)) return "MYR"
        if (Regex("""\bRP\.?\s*[0-9]""").containsMatchIn(upper)) return "IDR"
        if (Regex("""[0-9]\s*FT\b""").containsMatchIn(upper)) return "HUF"
        if (Regex("""[0-9]\s*LEI\b""").containsMatchIn(upper)) return "RON"

        if (raw.contains("₨") || Regex("""\bRS\.?\s*[0-9]""").containsMatchIn(upper)) {
            val rupeeCurrencies = setOf("INR", "PKR", "LKR", "MUR")
            return if (homeCurrency.uppercase() in rupeeCurrencies) homeCurrency.uppercase() else "INR"
        }
        if (Regex("""\bKR\b""").containsMatchIn(upper)) {
            val nordic = setOf("SEK", "NOK", "DKK", "ISK")
            return if (homeCurrency.uppercase() in nordic) homeCurrency.uppercase() else "SEK"
        }
        if (raw.contains("£")) {
            val poundCurrencies = setOf("GBP", "EGP", "LBP")
            return if (homeCurrency.uppercase() in poundCurrencies) homeCurrency.uppercase() else "GBP"
        }
        if (raw.contains("¥")) {
            val yenCurrencies = setOf("JPY", "CNY")
            return if (homeCurrency.uppercase() in yenCurrencies) homeCurrency.uppercase() else "JPY"
        }
        if (raw.contains("$")) {
            val dollarCurrencies = setOf("USD", "CAD", "AUD", "SGD", "HKD", "MXN", "NZD", "TWD", "ARS", "CLP", "COP", "UYU", "DOP")
            return if (homeCurrency.uppercase() in dollarCurrencies) homeCurrency.uppercase() else "USD"
        }
        return null
    }

    suspend fun loadCachedRates(prefs: PreferencesManager) {
        val (json, _) = prefs.getCachedRates()
        if (!json.isNullOrBlank()) {
            parseRatesJson(json)?.takeIf { it.isNotEmpty() }?.let { cachedRates = it }
        }
    }

    suspend fun refreshRatesIfNeeded(prefs: PreferencesManager, force: Boolean = false) {
        loadCachedRates(prefs)
        val (_, lastUpdated) = prefs.getCachedRates()
        val now = System.currentTimeMillis()
        if (!force && lastUpdated > 0L && (now - lastUpdated) < 86_400_000L) {
            return
        }

        withContext(Dispatchers.IO) {
            runCatching {
                val conn = (URL("https://open.er-api.com/v6/latest/USD").openConnection() as HttpURLConnection).apply {
                    connectTimeout = 8000
                    readTimeout = 8000
                    requestMethod = "GET"
                }
                if (conn.responseCode == 200) {
                    val body = conn.inputStream.bufferedReader().use { it.readText() }
                    val root = JSONObject(body)
                    val ratesObj = root.optJSONObject("rates") ?: return@runCatching
                    val map = mutableMapOf<String, Double>()
                    val keys = ratesObj.keys()
                    while (keys.hasNext()) {
                        val k = keys.next()
                        val v = ratesObj.optDouble(k, -1.0)
                        if (v > 0.0) map[k] = v
                    }
                    if (map.isNotEmpty()) {
                        cachedRates = map
                        prefs.saveCachedRates(ratesObj.toString(), now)
                    }
                }
                conn.disconnect()
            }
        }
    }

    private fun parseRatesJson(json: String): Map<String, Double>? = runCatching {
        val obj = JSONObject(json)
        val map = mutableMapOf<String, Double>()
        val keys = obj.keys()
        while (keys.hasNext()) {
            val k = keys.next()
            val v = obj.optDouble(k, -1.0)
            if (v > 0.0) map[k] = v
        }
        map
    }.getOrNull()
}
