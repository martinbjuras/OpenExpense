package com.openexpense.app.service

import java.text.NumberFormat
import java.util.Currency
import java.util.Locale
import kotlin.math.abs

object CurrencyFormatter {
    val commonCurrencies: List<Pair<String, String>> = listOf(
        "USD" to "USD ($)",
        "EUR" to "EUR (€)",
        "GBP" to "GBP (£)",
        "QAR" to "QAR (QR)",
        "AED" to "AED (د.إ)",
        "SAR" to "SAR (﷼)",
        "KWD" to "KWD (KD)",
        "BHD" to "BHD (BD)",
        "OMR" to "OMR",
        "CAD" to "CAD (CA$)",
        "AUD" to "AUD (A$)",
        "NZD" to "NZD (NZ$)",
        "CHF" to "CHF",
        "SEK" to "SEK (kr)",
        "NOK" to "NOK (kr)",
        "DKK" to "DKK (kr)",
        "JPY" to "JPY (¥)",
        "KRW" to "KRW (₩)",
        "SGD" to "SGD (S$)",
        "HKD" to "HKD (HK$)",
        "INR" to "INR (₹)",
        "THB" to "THB (฿)",
        "TRY" to "TRY (₺)",
        "BRL" to "BRL (R$)",
        "MXN" to "MXN (MX$)",
        "PLN" to "PLN (zł)",
        "ZAR" to "ZAR (R)"
    )

    fun symbol(currencyCode: String): String {
        return runCatching {
            Currency.getInstance(currencyCode.uppercase()).symbol
        }.getOrDefault(currencyCode.uppercase())
    }

    fun format(
        amount: Double,
        currencyCode: String,
        showSign: Boolean = false
    ): String {
        val code = currencyCode.ifBlank { "USD" }.uppercase()
        val formatted = runCatching {
            val nf = NumberFormat.getCurrencyInstance(Locale.getDefault())
            nf.currency = Currency.getInstance(code)
            nf.minimumFractionDigits = 2
            nf.maximumFractionDigits = 2
            nf.format(abs(amount))
        }.getOrElse {
            String.format(Locale.US, "%s %.2f", code, abs(amount))
        }

        return when {
            showSign && amount > 0 -> "+$formatted"
            showSign && amount < 0 -> "-$formatted"
            !showSign && amount < 0 -> "-$formatted"
            else -> formatted
        }
    }
}
