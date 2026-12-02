package com.openexpense.app.service

import com.openexpense.app.data.dao.OpenExpenseDao
import com.openexpense.app.data.entities.CardEntity
import com.openexpense.app.data.entities.CategoryEntity
import com.openexpense.app.data.entities.MerchantRuleEntity

object CategorizationEngine {
    val builtInKeywords: List<Pair<List<String>, String>> = listOf(
        listOf("starbucks", "espresso", "coffee", "cafe", "roaster", "dunkin", "peet", "blue bottle", "costa", "joe & the juice", "waynes") to "Coffee",
        listOf("uber", "lyft", "bolt", "taxi", "metro", "subway", "transit", "shell", "chevron", "exxon", "bp", "circle k", "parking", "easypark", "lime", "voi", "train", "airline", "sas", "delta", "united") to "Transport",
        listOf("whole foods", "trader joe", "kroger", "safeway", "aldi", "lidl", "ica", "coop", "rema", "meny", "kiwi", "tesco", "sainsbury", "carrefour", "costco", "walmart", "grocery", "supermarket", "market") to "Groceries",
        listOf("mcdonald", "chipotle", "sweetgreen", "burger", "pizza", "sushi", "ramen", "taco", "kfc", "wendy", "domino", "doordash", "ubereats", "deliveroo", "wolt", "foodora", "restaurant", "bistro", "bakery", "diner") to "Food",
        listOf("amazon", "target", "ikea", "apple store", "zara", "h&m", "uniqlo", "nike", "adidas", "sephora", "best buy", "etsy", "ebay", "zalando", "asos", "hm.com") to "Shopping",
        listOf("netflix", "spotify", "hulu", "disney", "cinema", "amc", "imax", "steam", "playstation", "nintendo", "xbox", "ticketmaster", "concert", "bowling", "arcade") to "Entertainment",
        listOf("pharmacy", "cvs", "walgreens", "boots", "apotek", "clinic", "dental", "doctor", "hospital", "gym", "fitness", "equinox", "sats", "barry", "pilates") to "Health",
        listOf("electric", "water", "internet", "comcast", "verizon", "at&t", "t-mobile", "telia", "telenor", "icloud", "openai", "insurance", "rent", "utility") to "Bills"
    )

    suspend fun matchCard(rawCardName: String?, dao: OpenExpenseDao): CardEntity? {
        val raw = rawCardName?.trim()?.lowercase()
        if (raw.isNullOrEmpty()) return null

        val cards = dao.getAllCards()
        cards.firstOrNull { it.effectiveMatchKeyword == raw || it.name.lowercase() == raw }?.let { return it }

        return cards
            .filter { it.effectiveMatchKeyword.isNotEmpty() && (raw.contains(it.effectiveMatchKeyword) || it.effectiveMatchKeyword.contains(raw)) }
            .maxByOrNull { it.effectiveMatchKeyword.length }
    }

    suspend fun matchCategory(
        merchant: String,
        overrideName: String? = null,
        card: CardEntity? = null,
        dao: OpenExpenseDao
    ): CategoryEntity? {
        val categories = dao.getAllCategories()
        if (categories.isEmpty()) return null

        // 1. Explicit override
        val cleanedOverride = overrideName?.trim()
        if (!cleanedOverride.isNullOrEmpty()) {
            categories.firstOrNull { it.name.equals(cleanedOverride, ignoreCase = true) }?.let { return it }
        }

        val normalized = merchant.trim().lowercase()
        if (normalized.isNotEmpty()) {
            // 2. Learned user rules
            val rules = dao.getAllMerchantRules()
            rules.firstOrNull { it.keyword == normalized }?.let { exact ->
                categories.firstOrNull { it.name.equals(exact.categoryName, ignoreCase = true) }?.let { return it }
            }

            val partialRules = rules
                .filter { it.keyword.isNotEmpty() && normalized.contains(it.keyword) }
                .sortedByDescending { it.keyword.length }
            for (rule in partialRules) {
                categories.firstOrNull { it.name.equals(rule.categoryName, ignoreCase = true) }?.let { return it }
            }

            // 3. Built-in keyword map
            for ((keywords, categoryName) in builtInKeywords) {
                if (keywords.any { normalized.contains(it) }) {
                    categories.firstOrNull { it.name.equals(categoryName, ignoreCase = true) }?.let { return it }
                }
            }
        }

        // 4. Card default category fallback
        val cardDefault = card?.defaultCategoryName?.trim()
        if (!cardDefault.isNullOrEmpty()) {
            categories.firstOrNull { it.name.equals(cardDefault, ignoreCase = true) }?.let { return it }
        }

        // 5. Fallback
        return categories.firstOrNull { it.name.equals("Other", ignoreCase = true) } ?: categories.last()
    }

    suspend fun learnRule(merchant: String, categoryName: String, dao: OpenExpenseDao) {
        val key = merchant.trim().lowercase()
        if (key.isEmpty()) return
        val existing = dao.findMerchantRuleByKeyword(key)
        if (existing != null) {
            dao.upsertMerchantRule(existing.copy(categoryName = categoryName))
        } else {
            dao.upsertMerchantRule(MerchantRuleEntity(keyword = key, categoryName = categoryName))
        }
    }

    fun parseAmount(raw: String): Double? {
        val trimmed = raw.trim()
        if (trimmed.isEmpty()) return null
        val filtered = trimmed.filter { it in '0'..'9' || it == '.' || it == ',' }
        if (filtered.isEmpty()) return null

        val normalized = when {
            filtered.contains(',') && filtered.contains('.') -> {
                val lastComma = filtered.lastIndexOf(',')
                val lastDot = filtered.lastIndexOf('.')
                if (lastComma > lastDot) {
                    filtered.replace(".", "").replace(",", ".")
                } else {
                    filtered.replace(",", "")
                }
            }
            filtered.contains(',') -> {
                val parts = filtered.split(',')
                if (parts.size == 2 && parts[1].length <= 2) {
                    filtered.replace(",", ".")
                } else {
                    filtered.replace(",", "")
                }
            }
            else -> filtered
        }
        return normalized.toDoubleOrNull()
    }
}
