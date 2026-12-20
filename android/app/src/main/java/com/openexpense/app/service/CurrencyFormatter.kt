package com.openexpense.app.service

import java.text.NumberFormat
import java.util.Currency
import java.util.Locale
import kotlin.math.abs

object CurrencyFormatter {
    val commonCurrencies: List<Pair<String, String>> = listOf(
        // Major
        "USD" to "USD ($)",
        "EUR" to "EUR (€)",
        "GBP" to "GBP (£)",
        // Middle East & North Africa
        "EGP" to "EGP (E£)",
        "QAR" to "QAR (QR)",
        "AED" to "AED (د.إ)",
        "SAR" to "SAR (﷼)",
        "KWD" to "KWD (KD)",
        "BHD" to "BHD (BD)",
        "OMR" to "OMR (ر.ع)",
        "JOD" to "JOD (JD)",
        "LBP" to "LBP (L£)",
        "MAD" to "MAD (د.م)",
        "TND" to "TND (DT)",
        "DZD" to "DZD (DA)",
        "IQD" to "IQD",
        "ILS" to "ILS (₪)",
        "TRY" to "TRY (₺)",
        // Americas
        "CAD" to "CAD (CA$)",
        "MXN" to "MXN (MX$)",
        "BRL" to "BRL (R$)",
        "ARS" to "ARS (AR$)",
        "CLP" to "CLP (CL$)",
        "COP" to "COP (CO$)",
        "PEN" to "PEN (S/)",
        "UYU" to "UYU (\$U)",
        "DOP" to "DOP (RD$)",
        "CRC" to "CRC (₡)",
        // Europe
        "CHF" to "CHF",
        "SEK" to "SEK (kr)",
        "NOK" to "NOK (kr)",
        "DKK" to "DKK (kr)",
        "PLN" to "PLN (zł)",
        "CZK" to "CZK (Kč)",
        "HUF" to "HUF (Ft)",
        "RON" to "RON (lei)",
        "BGN" to "BGN (лв)",
        "ISK" to "ISK (kr)",
        "RSD" to "RSD",
        "UAH" to "UAH (₴)",
        "GEL" to "GEL (₾)",
        // Asia-Pacific
        "AUD" to "AUD (A$)",
        "NZD" to "NZD (NZ$)",
        "JPY" to "JPY (¥)",
        "CNY" to "CNY (CN¥)",
        "HKD" to "HKD (HK$)",
        "TWD" to "TWD (NT$)",
        "KRW" to "KRW (₩)",
        "SGD" to "SGD (S$)",
        "MYR" to "MYR (RM)",
        "THB" to "THB (฿)",
        "IDR" to "IDR (Rp)",
        "PHP" to "PHP (₱)",
        "VND" to "VND (₫)",
        "INR" to "INR (₹)",
        "PKR" to "PKR (Rs)",
        "BDT" to "BDT (৳)",
        "LKR" to "LKR (Rs)",
        // Africa
        "ZAR" to "ZAR (R)",
        "NGN" to "NGN (₦)",
        "KES" to "KES (KSh)",
        "GHS" to "GHS (₵)",
        "ETB" to "ETB (Br)",
        "TZS" to "TZS",
        "UGX" to "UGX",
        "MUR" to "MUR (Rs)",
        "XOF" to "XOF (CFA)",
        "XAF" to "XAF (FCFA)"
    )

    fun pickerCurrencies(extraCode: String? = null): List<Pair<String, String>> {
        val code = extraCode?.trim()?.uppercase().orEmpty()
        if (code.isEmpty() || commonCurrencies.any { it.first == code }) {
            return commonCurrencies
        }
        val sym = symbol(code)
        val label = if (sym == code) code else "$code ($sym)"
        return commonCurrencies + (code to label)
    }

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
