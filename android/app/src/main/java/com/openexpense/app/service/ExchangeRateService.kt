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
        "USD" to 1.0,
        "EUR" to 0.92,
        "GBP" to 0.79,
        "QAR" to 3.64,
        "AED" to 3.67,
        "SAR" to 3.75,
        "KWD" to 0.31,
        "BHD" to 0.376,
        "OMR" to 0.385,
        "CAD" to 1.38,
        "AUD" to 1.53,
        "NZD" to 1.67,
        "CHF" to 0.88,
        "SEK" to 10.65,
        "NOK" to 10.95,
        "DKK" to 6.88,
        "JPY" to 152.0,
        "KRW" to 1380.0,
        "SGD" to 1.34,
        "HKD" to 7.78,
        "INR" to 84.0,
        "THB" to 34.5,
        "TRY" to 34.2,
        "BRL" to 5.75,
        "MXN" to 20.0,
        "PLN" to 4.02,
        "ZAR" to 18.0
    )

    @Volatile
    private var cachedRates: Map<String, Double> = fallbackRatesPerUSD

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

        val knownCodes = fallbackRatesPerUSD.keys.sortedByDescending { it.length }
        for (code in knownCodes) {
            if (Regex("\\b$code\\b").containsMatchIn(upper)) {
                return code
            }
        }

        if (raw.contains("€")) return "EUR"
        if (raw.contains("£")) return "GBP"
        if (raw.contains("¥")) return "JPY"
        if (raw.contains("₹")) return "INR"
        if (raw.contains("₩")) return "KRW"
        if (raw.contains("₺")) return "TRY"
        if (raw.contains("฿")) return "THB"
        if (raw.contains("zł", ignoreCase = true)) return "PLN"
        if (raw.contains("CA$")) return "CAD"
        if (raw.contains("A$")) return "AUD"
        if (raw.contains("NZ$")) return "NZD"
        if (raw.contains("HK$")) return "HKD"
        if (raw.contains("S$")) return "SGD"
        if (raw.contains("MX$")) return "MXN"
        if (raw.contains("R$")) return "BRL"
        if (raw.contains("QR") || raw.contains("ر.ق")) return "QAR"
        if (raw.contains("د.إ")) return "AED"
        if (raw.contains("﷼")) return "SAR"
        if (Regex("\\bKD\\b").containsMatchIn(upper)) return "KWD"
        if (Regex("\\bBD\\b").containsMatchIn(upper)) return "BHD"
        if (Regex("\\bKR\\b").containsMatchIn(upper)) {
            val nordic = setOf("SEK", "NOK", "DKK")
            return if (homeCurrency.uppercase() in nordic) homeCurrency.uppercase() else "SEK"
        }
        if (raw.contains("$")) {
            val dollarCurrencies = setOf("USD", "CAD", "AUD", "SGD", "HKD", "MXN", "NZD")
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
