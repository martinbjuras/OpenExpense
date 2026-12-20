package com.openexpense.app.service

import com.openexpense.app.data.PreferencesManager
import com.openexpense.app.data.dao.OpenExpenseDao
import kotlin.math.round

/**
 * Handles lossless conversion of existing local Room records and monthly budget
 * when the user changes their default app currency.
 */
object CurrencyMigrationService {
    suspend fun migrateAll(
        oldCurrency: String,
        newCurrency: String,
        dao: OpenExpenseDao,
        prefsManager: PreferencesManager
    ) {
        val oldCode = oldCurrency.trim().uppercase()
        val newCode = newCurrency.trim().uppercase()
        if (oldCode.isEmpty() || newCode.isEmpty() || oldCode == newCode) return

        // 1. Expenses
        val expenses = dao.getAllExpenses()
        for (expense in expenses) {
            val origAmount = expense.originalAmount
            val origCurrency = expense.originalCurrency?.trim()?.uppercase().orEmpty()
            val updated = if (origAmount != null && origCurrency.isNotEmpty()) {
                if (origCurrency == newCode) {
                    expense.copy(
                        amount = origAmount,
                        originalAmount = null,
                        originalCurrency = null
                    )
                } else {
                    expense.copy(
                        amount = ExchangeRateService.convert(origAmount, origCurrency, newCode)
                    )
                }
            } else {
                expense.copy(
                    amount = ExchangeRateService.convert(expense.amount, oldCode, newCode),
                    originalAmount = expense.amount,
                    originalCurrency = oldCode
                )
            }
            dao.upsertExpense(updated)
        }

        // 2. Income entries
        val incomeEntries = dao.getAllIncome()
        for (entry in incomeEntries) {
            val origAmount = entry.originalAmount
            val origCurrency = entry.originalCurrency?.trim()?.uppercase().orEmpty()
            val updated = if (origAmount != null && origCurrency.isNotEmpty()) {
                if (origCurrency == newCode) {
                    entry.copy(
                        amount = origAmount,
                        originalAmount = null,
                        originalCurrency = null
                    )
                } else {
                    entry.copy(
                        amount = ExchangeRateService.convert(origAmount, origCurrency, newCode)
                    )
                }
            } else {
                entry.copy(
                    amount = ExchangeRateService.convert(entry.amount, oldCode, newCode),
                    originalAmount = entry.amount,
                    originalCurrency = oldCode
                )
            }
            dao.upsertIncome(updated)
        }

        // 3. Recurring bills (pin implicit home-currency bills to oldCode)
        val recurringItems = dao.getAllRecurringExpenses()
        for (item in recurringItems) {
            val existingCode = item.currencyCode?.trim()?.uppercase().orEmpty()
            val nextCurrency: String? = when {
                existingCode.isEmpty() -> oldCode
                existingCode == newCode -> null
                else -> item.currencyCode
            }
            if (nextCurrency != item.currencyCode) {
                dao.updateRecurringExpense(item.copy(currencyCode = nextCurrency))
            }
        }

        // 4. Monthly budget target
        val currentBudget = prefsManager.currentPreferences().monthlyBudgetAmount
        if (currentBudget > 0.0) {
            val convertedBudget = round(ExchangeRateService.convert(currentBudget, oldCode, newCode))
            prefsManager.setMonthlyBudgetAmount(convertedBudget)
        }
    }
}
