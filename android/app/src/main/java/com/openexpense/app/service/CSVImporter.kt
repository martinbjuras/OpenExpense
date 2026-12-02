package com.openexpense.app.service

import com.openexpense.app.data.dao.OpenExpenseDao
import com.openexpense.app.data.entities.ExpenseEntity
import com.openexpense.app.data.entities.IncomeEntryEntity
import java.text.SimpleDateFormat
import java.util.Locale

data class CSVImportResult(
    val importedExpenses: Int,
    val importedIncome: Int,
    val skippedRows: Int
)

object CSVImporter {
    private val dateFormats = listOf(
        "yyyy-MM-dd'T'HH:mm:ss'Z'",
        "yyyy-MM-dd'T'HH:mm:ss",
        "yyyy-MM-dd HH:mm:ss",
        "yyyy-MM-dd",
        "MM/dd/yyyy",
        "dd/MM/yyyy"
    ).map { SimpleDateFormat(it, Locale.US) }

    suspend fun importCSV(csvText: String, dao: OpenExpenseDao): CSVImportResult {
        val lines = csvText.lines().filter { it.isNotBlank() }
        if (lines.size < 2) return CSVImportResult(0, 0, 0)

        val headers = parseRow(lines.first()).map { it.trim().lowercase() }
        val typeIdx = headers.indexOfFirst { it.contains("type") }
        val dateIdx = headers.indexOfFirst { it.contains("date") }
        val amountIdx = headers.indexOfFirst { it.contains("amount") || it.contains("sum") || it.contains("total") }
        val merchantIdx = headers.indexOfFirst { it.contains("merchant") || it.contains("description") || it.contains("title") || it.contains("source") }
        val categoryIdx = headers.indexOfFirst { it.contains("category") }
        val cardIdx = headers.indexOfFirst { it.contains("card") || it.contains("account") }
        val noteIdx = headers.indexOfFirst { it.contains("note") || it.contains("memo") }

        if (amountIdx == -1) return CSVImportResult(0, 0, lines.size - 1)

        var expensesCount = 0
        var incomeCount = 0
        var skipped = 0

        for (line in lines.drop(1)) {
            val cols = parseRow(line)
            val rawAmount = cols.getOrNull(amountIdx) ?: ""
            val amount = CategorizationEngine.parseAmount(rawAmount)
            if (amount == null || amount <= 0.0) {
                skipped++
                continue
            }

            val isIncome = typeIdx >= 0 && cols.getOrNull(typeIdx)?.trim()?.equals("income", ignoreCase = true) == true
            val dateMillis = dateIdx.takeIf { it >= 0 }?.let { parseDate(cols.getOrNull(it).orEmpty()) }
                ?: System.currentTimeMillis()
            val merchant = merchantIdx.takeIf { it >= 0 }?.let { cols.getOrNull(it)?.trim() }
                ?.takeIf { it.isNotEmpty() } ?: "Imported Transaction"
            val note = noteIdx.takeIf { it >= 0 }?.let { cols.getOrNull(it)?.trim() }.orEmpty()
            val rawCard = cardIdx.takeIf { it >= 0 }?.let { cols.getOrNull(it)?.trim() }
            val matchedCard = CategorizationEngine.matchCard(rawCard, dao)

            if (isIncome) {
                dao.upsertIncome(
                    IncomeEntryEntity(
                        amount = amount,
                        source = merchant,
                        accountLabel = rawCard.orEmpty(),
                        dateMillis = dateMillis,
                        note = note,
                        cardId = matchedCard?.id
                    )
                )
                incomeCount++
            } else {
                val categoryOverride = categoryIdx.takeIf { it >= 0 }?.let { cols.getOrNull(it)?.trim() }
                val matchedCat = CategorizationEngine.matchCategory(
                    merchant = merchant,
                    overrideName = categoryOverride,
                    card = matchedCard,
                    dao = dao
                )
                dao.upsertExpense(
                    ExpenseEntity(
                        amount = amount,
                        merchant = merchant,
                        dateMillis = dateMillis,
                        note = note,
                        cardName = rawCard?.takeIf { it.isNotEmpty() },
                        categoryId = matchedCat?.id,
                        cardId = matchedCard?.id
                    )
                )
                expensesCount++
            }
        }

        return CSVImportResult(expensesCount, incomeCount, skipped)
    }

    private fun parseDate(raw: String): Long? {
        val cleaned = raw.trim()
        if (cleaned.isEmpty()) return null
        for (fmt in dateFormats) {
            runCatching { fmt.parse(cleaned)?.time }.getOrNull()?.let { return it }
        }
        return null
    }

    private fun parseRow(line: String): List<String> {
        val result = mutableListOf<String>()
        val sb = StringBuilder()
        var inQuotes = false
        var i = 0
        while (i < line.length) {
            val c = line[i]
            when {
                c == '"' && inQuotes && i + 1 < line.length && line[i + 1] == '"' -> {
                    sb.append('"')
                    i++
                }
                c == '"' -> inQuotes = !inQuotes
                c == ',' && !inQuotes -> {
                    result.add(sb.toString())
                    sb.clear()
                }
                else -> sb.append(c)
            }
            i++
        }
        result.add(sb.toString())
        return result
    }
}
