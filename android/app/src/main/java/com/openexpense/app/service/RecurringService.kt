package com.openexpense.app.service

import com.openexpense.app.data.dao.OpenExpenseDao
import com.openexpense.app.data.entities.ExpenseEntity
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import kotlin.math.abs

object RecurringService {
    fun monthKey(timeMillis: Long = System.currentTimeMillis()): String {
        val fmt = SimpleDateFormat("yyyy-MM", Locale.US)
        return fmt.format(Date(timeMillis))
    }

    suspend fun backfillRecurringFlags(dao: OpenExpenseDao) {
        val recurring = dao.getAllRecurringExpenses()
        val expenses = dao.getNonRecurringExpenses()
        if (expenses.isEmpty()) return

        for (expense in expenses) {
            val matchesNote = expense.note.equals("Monthly recurring", ignoreCase = true)
            val matchesRule = recurring.any { rule ->
                rule.title.equals(expense.merchant, ignoreCase = true) &&
                    abs(rule.amount - expense.amount) < 0.01
            }
            if (matchesNote || matchesRule) {
                dao.upsertExpense(expense.copy(isRecurring = true))
            }
        }
    }

    suspend fun processDueRecurringExpenses(
        dao: OpenExpenseDao,
        homeCurrency: String,
        nowMillis: Long = System.currentTimeMillis()
    ): Int {
        backfillRecurringFlags(dao)
        val activeItems = dao.getActiveRecurringExpenses()
        if (activeItems.isEmpty()) return 0

        val cal = Calendar.getInstance().apply { timeInMillis = nowMillis }
        val currentKey = monthKey(nowMillis)
        val currentDay = cal.get(Calendar.DAY_OF_MONTH)
        val daysInMonth = cal.getActualMaximum(Calendar.DAY_OF_MONTH)
        val cardsById = dao.getAllCards().associateBy { it.id }

        var loggedCount = 0
        for (item in activeItems) {
            if (item.lastLoggedMonthKey == currentKey) continue
            val targetDay = minOf(item.dayOfMonth, daysInMonth)
            if (currentDay < targetDay) continue

            val dueCal = Calendar.getInstance().apply {
                timeInMillis = nowMillis
                set(Calendar.DAY_OF_MONTH, targetDay)
                set(Calendar.HOUR_OF_DAY, 9)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }

            val isForeign = item.isForeignCurrency(homeCurrency)
            val converted = if (isForeign && !item.currencyCode.isNullOrBlank()) {
                ExchangeRateService.convert(item.amount, item.currencyCode, homeCurrency)
            } else {
                item.amount
            }

            val expense = ExpenseEntity(
                amount = converted,
                merchant = item.title,
                dateMillis = dueCal.timeInMillis,
                note = item.note.ifEmpty { "Monthly recurring" },
                cardName = item.cardId?.let { cardsById[it]?.name },
                isAutoLogged = false,
                isRecurring = true,
                originalAmount = if (isForeign) item.amount else null,
                originalCurrency = if (isForeign) item.currencyCode else null,
                categoryId = item.categoryId,
                cardId = item.cardId
            )
            dao.upsertExpense(expense)
            dao.updateRecurringExpense(item.copy(lastLoggedMonthKey = currentKey))
            loggedCount++
        }
        return loggedCount
    }
}
