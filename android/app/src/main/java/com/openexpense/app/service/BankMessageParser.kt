package com.openexpense.app.service

import com.openexpense.app.data.entities.BankParseRuleEntity

data class ParsedBankMessage(
    val amount: Double,
    val detectedCurrency: String?,
    val merchant: String,
    val isIncome: Boolean,
    val matchedRule: BankParseRuleEntity?
)

object BankMessageParser {
    fun parse(
        message: String,
        rules: List<BankParseRuleEntity>,
        homeCurrency: String
    ): ParsedBankMessage? {
        val trimmed = message.trim()
        if (trimmed.isEmpty()) return null

        val lowered = trimmed.lowercase()
        val matchedRule = rules.firstOrNull { rule ->
            val key = rule.triggerKeyword.trim().lowercase()
            key.isNotEmpty() && lowered.contains(key)
        }

        // 1. Extract amount
        var amount: Double? = null
        if (matchedRule != null && matchedRule.amountRegex.isNotBlank()) {
            firstCapture(matchedRule.amountRegex, trimmed)?.let { captured ->
                amount = CategorizationEngine.parseAmount(captured)
            }
        }
        if (amount == null) {
            amount = extractSmartAmount(trimmed)
        }
        val finalAmount = amount?.takeIf { it > 0.0 } ?: return null

        // 2. Extract merchant
        var merchant: String? = null
        if (matchedRule != null && matchedRule.merchantRegex.isNotBlank()) {
            merchant = firstCapture(matchedRule.merchantRegex, trimmed)
        }
        if (merchant.isNullOrBlank()) {
            merchant = extractSmartMerchant(trimmed)
        }
        val cleanMerchant = merchant?.trim()?.takeIf { it.isNotEmpty() }
            ?: matchedRule?.name
            ?: "Bank Transaction"

        // 3. Determine income vs expense
        val isIncome = matchedRule?.isIncome ?: run {
            val incomeHints = listOf("received", "credited", "deposit", "salary", "payroll", "refunded")
            incomeHints.any { lowered.contains(it) }
        }

        val detectedCurrency = ExchangeRateService.detectCurrencyCode(trimmed, homeCurrency)

        return ParsedBankMessage(
            amount = finalAmount,
            detectedCurrency = detectedCurrency,
            merchant = cleanMerchant,
            isIncome = isIncome,
            matchedRule = matchedRule
        )
    }

    fun firstCapture(pattern: String, text: String): String? = runCatching {
        val regex = Regex(pattern, RegexOption.IGNORE_CASE)
        val match = regex.find(text) ?: return null
        if (match.groupValues.size > 1) match.groupValues[1] else match.groupValues[0]
    }.getOrNull()

    private fun extractSmartAmount(text: String): Double? {
        // 1. Check known currency symbols (including EGP formats like E£, L.E., ج.م)
        val symbolPatterns = listOf(
            """(?:E£|£E|L\.?E\.?|ج\.م|ر\.ق|د\.إ|ر\.س|د\.ك|د\.ب|ر\.ع|د\.أ|د\.م|QR|KD|BD|JD|RM|Rp\.?|Rs\.?|KSh|[$€£¥₹₩₺฿₪₱₫₦₴৳₾₡₵])\s*([0-9][0-9,\.]*)""",
            """([0-9][0-9,\.]*)\s*(?:E£|£E|L\.?E\.?|ج\.م|ر\.ق|د\.إ|ر\.س|kr|zł|Kč|Ft|lei)\b"""
        )
        for (pattern in symbolPatterns) {
            val raw = firstCapture(pattern, text) ?: continue
            val parsed = CategorizationEngine.parseAmount(raw)
            if (parsed != null && parsed > 0.0) return parsed
        }

        // 2. Check any known 3-letter ISO currency code adjacent to a number (e.g. "EGP 250.00", "250.00 EGP")
        val knownCodes = ExchangeRateService.allKnownCurrencyCodes()
        val isoPatterns = listOf(
            Triple(Regex("""\b([A-Z]{3})\s*([0-9][0-9,\.]*)""", RegexOption.IGNORE_CASE), 1, 2),
            Triple(Regex("""([0-9][0-9,\.]*)\s*([A-Z]{3})\b""", RegexOption.IGNORE_CASE), 2, 1)
        )
        for ((regex, codeGroup, amountGroup) in isoPatterns) {
            for (match in regex.findAll(text)) {
                val code = match.groupValues[codeGroup].uppercase()
                if (code in knownCodes) {
                    val parsed = CategorizationEngine.parseAmount(match.groupValues[amountGroup])
                    if (parsed != null && parsed > 0.0) return parsed
                }
            }
        }

        // 3. Fallback keyword & decimal amount patterns
        val fallbackPatterns = listOf(
            """(?:spent|paid|purchase|charged|debited|credited|received|amount|total)[^0-9]{0,12}([0-9][0-9,\.]*)""",
            """([0-9]+[\.,][0-9]{2})"""
        )
        for (pattern in fallbackPatterns) {
            val raw = firstCapture(pattern, text) ?: continue
            val parsed = CategorizationEngine.parseAmount(raw)
            if (parsed != null && parsed > 0.0) return parsed
        }
        return null
    }

    private fun extractSmartMerchant(text: String): String? {
        val patterns = listOf(
            """\bat\s+([A-Za-z0-9 &'\-\.]{2,40}?)(?:\s+(?:on|using|with|via|card|ending|for)\b|[\.,;\n]|$)""",
            """\bto\s+([A-Za-z0-9 &'\-\.]{2,40}?)(?:\s+(?:on|using|with|via|card|ending|for)\b|[\.,;\n]|$)""",
            """\bfrom\s+([A-Za-z0-9 &'\-\.]{2,40}?)(?:\s+(?:on|into|to)\b|[\.,;\n]|$)"""
        )
        for (pattern in patterns) {
            val match = firstCapture(pattern, text)?.trim()
            if (!match.isNullOrEmpty()) return match
        }
        return null
    }
}
