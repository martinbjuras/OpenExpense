package com.openexpense.app.service

import com.openexpense.app.data.entities.BankParseRuleEntity

data class ParsedBankMessage(
    val amount: Double,
    val detectedCurrency: String?,
    val merchant: String,
    val isIncome: Boolean,
    val matchedRule: BankParseRuleEntity?,
    val extractedCardName: String? = null
)

object BankMessageParser {
    private val genericNotificationTitles = setOf(
        "google wallet", "google pay", "gpay", "samsung wallet", "samsung pay",
        "huawei wallet", "xiaomi pay", "garmin pay", "fitbit pay", "curve",
        "revolut", "wise", "monzo", "starling", "n26", "chime", "paypal",
        "venmo", "cash app", "klarna", "phonepe", "paytm", "wallet",
        "payment", "payment successful", "payment approved", "payment received",
        "card payment", "card purchase", "debit card", "credit card",
        "debit card alert", "credit card alert", "card alert", "transaction",
        "transaction alert", "purchase", "purchase alert", "bank alert",
        "tap to pay", "contactless payment", "new transaction"
    )

    private val noiseKeywords = listOf(
        "otp", "one-time", "one time password", "verification code", "security code",
        "passcode", "login code", "2fa", "do not share", "never share",
        "promo code", "cashback offer", "off your next", "discount", "limited offer",
        "statement is ready", "bill is due", "payment due", "due soon",
        "declined", "failed", "unsuccessful", "insufficient funds", "was rejected",
        "cancelled", "canceled", "verify your"
    )

    private val paymentActionCues = listOf(
        "paid", "spent", "purchase", "charged", "debited", "credited",
        "payment of", "transaction of", "tap to pay", "contactless",
        "pos purchase", "card ending", "card *", "••••", "****",
        "with visa", "with mastercard", "with amex", "with american express",
        "with discover", "with card", "using card", "sent you", "received",
        "transferred", "withdrew", "withdrawal", "pos txn"
    )

    /** Returns true if the notification looks like an OTP, promo, reminder, or declined alert. */
    fun isNonTransactionNoise(text: String): Boolean {
        val lowered = text.lowercase()
        return noiseKeywords.any { lowered.contains(it) }
    }

    /** Returns true if a notification from a general app looks like a genuine card/payment alert. */
    fun looksLikeCardPaymentNotification(title: String, text: String): Boolean {
        val combined = "$title $text".trim()
        if (combined.isBlank() || isNonTransactionNoise(combined)) return false
        val lowered = combined.lowercase()
        return paymentActionCues.any { lowered.contains(it) }
    }

    fun parse(
        message: String,
        rules: List<BankParseRuleEntity>,
        homeCurrency: String,
        notificationTitle: String? = null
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

        // 2. Extract card name (e.g. "Visa •••• 1234", "Mastercard 5678", "Card ending 4321")
        val extractedCard = extractCardName(trimmed)

        // 3. Extract merchant
        var merchant: String? = null
        if (matchedRule != null && matchedRule.merchantRegex.isNotBlank()) {
            merchant = firstCapture(matchedRule.merchantRegex, trimmed)
        }
        if (merchant.isNullOrBlank()) {
            merchant = extractSmartMerchant(trimmed)
        }
        if (merchant.isNullOrBlank() && !notificationTitle.isNullOrBlank()) {
            val candidateTitle = notificationTitle.trim()
            if (isLikelyMerchantTitle(candidateTitle)) {
                merchant = candidateTitle
            }
        }
        val cleanMerchant = merchant?.trim()?.takeIf { it.isNotEmpty() }
            ?: matchedRule?.name
            ?: "Card Payment"

        // 4. Determine income vs expense
        val isIncome = matchedRule?.isIncome ?: run {
            val incomeHints = listOf("received", "credited", "deposit", "salary", "payroll", "refunded", "sent you")
            incomeHints.any { lowered.contains(it) }
        }

        val detectedCurrency = ExchangeRateService.detectCurrencyCode(trimmed, homeCurrency)

        return ParsedBankMessage(
            amount = finalAmount,
            detectedCurrency = detectedCurrency,
            merchant = cleanMerchant,
            isIncome = isIncome,
            matchedRule = matchedRule,
            extractedCardName = extractedCard
        )
    }

    private fun isLikelyMerchantTitle(title: String): Boolean {
        val cleaned = title.trim()
        if (cleaned.length < 2 || cleaned.length > 48) return false
        val lowered = cleaned.lowercase()
        if (lowered in genericNotificationTitles) return false
        if (lowered.startsWith("paid ") || lowered.startsWith("you paid") ||
            lowered.startsWith("you spent") || lowered.startsWith("spent ") ||
            lowered.startsWith("payment ") || lowered.startsWith("purchase ") ||
            lowered.startsWith("card ") || lowered.startsWith("transaction ")
        ) return false
        // Skip titles that are just an amount or masked card digits
        if (Regex("""^[+$€£¥₹0-9\s.,•*]+$""").matches(cleaned)) return false
        if (cleaned.contains("••••") || cleaned.contains("****")) return false
        return true
    }

    fun extractCardName(text: String): String? {
        val patterns = listOf(
            // e.g. "Visa •••• 1234", "Mastercard 4567", "Amex *9012", "American Express ending in 1234"
            """\b((?:Visa|Mastercard|MasterCard|Amex|American Express|Discover|Meeza|Mada|RuPay|Maestro|JCB|UnionPay)(?:\s+(?:Debit|Credit|Card))?(?:\s+(?:ending(?:\s+in)?|#|•{2,4}|\*{2,4}))?\s*[0-9]{4})\b""",
            // e.g. "using Main Card", "with Sapphire Card"
            """\b(?:using|with)\s+([A-Za-z0-9][A-Za-z0-9 '\-]{1,28}\s+Card)\b""",
            // e.g. "card ending in 1234", "card *1234", "card •••• 1234"
            """\b((?:Debit|Credit)?\s*Card\s+(?:ending(?:\s+in)?|#|•{2,4}|\*{1,4})\s*[0-9]{4})\b""",
            // e.g. "•••• 1234" or "****1234"
            """((?:•{2,4}|\*{2,4})\s*[0-9]{4})\b"""
        )
        for (pattern in patterns) {
            val match = firstCapture(pattern, text)?.replace(Regex("\\s+"), " ")?.trim()
            if (!match.isNullOrEmpty()) return match
        }
        return null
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
            """\bmerchant\s*[:\-]\s*([A-Za-z0-9 &'\-\.]{2,40}?)(?:\s+(?:on|using|with|via|card|ending|for)\b|[\.,;\n]|$)""",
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
