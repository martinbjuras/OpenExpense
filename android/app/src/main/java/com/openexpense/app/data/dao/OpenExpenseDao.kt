package com.openexpense.app.data.dao

import androidx.room.Dao
import androidx.room.Delete
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Update
import com.openexpense.app.data.entities.BankParseRuleEntity
import com.openexpense.app.data.entities.CardEntity
import com.openexpense.app.data.entities.CategoryEntity
import com.openexpense.app.data.entities.ExpenseEntity
import com.openexpense.app.data.entities.IncomeEntryEntity
import com.openexpense.app.data.entities.MerchantRuleEntity
import com.openexpense.app.data.entities.RecurringExpenseEntity
import kotlinx.coroutines.flow.Flow

@Dao
interface OpenExpenseDao {
    // Expenses
    @Query("SELECT * FROM expenses ORDER BY dateMillis DESC")
    fun observeExpenses(): Flow<List<ExpenseEntity>>

    @Query("SELECT * FROM expenses ORDER BY dateMillis DESC")
    suspend fun getAllExpenses(): List<ExpenseEntity>

    @Query("SELECT * FROM expenses WHERE isRecurring = 0")
    suspend fun getNonRecurringExpenses(): List<ExpenseEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertExpense(expense: ExpenseEntity)

    @Delete
    suspend fun deleteExpense(expense: ExpenseEntity)

    // Categories
    @Query("SELECT * FROM categories ORDER BY sortOrder ASC")
    fun observeCategories(): Flow<List<CategoryEntity>>

    @Query("SELECT * FROM categories ORDER BY sortOrder ASC")
    suspend fun getAllCategories(): List<CategoryEntity>

    @Query("SELECT COUNT(*) FROM categories")
    suspend fun countCategories(): Int

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertCategory(category: CategoryEntity)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertCategories(categories: List<CategoryEntity>)

    @Delete
    suspend fun deleteCategory(category: CategoryEntity)

    // Cards
    @Query("SELECT * FROM cards ORDER BY sortOrder ASC")
    fun observeCards(): Flow<List<CardEntity>>

    @Query("SELECT * FROM cards ORDER BY sortOrder ASC")
    suspend fun getAllCards(): List<CardEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertCard(card: CardEntity)

    @Delete
    suspend fun deleteCard(card: CardEntity)

    // Income
    @Query("SELECT * FROM income_entries ORDER BY dateMillis DESC")
    fun observeIncome(): Flow<List<IncomeEntryEntity>>

    @Query("SELECT * FROM income_entries ORDER BY dateMillis DESC")
    suspend fun getAllIncome(): List<IncomeEntryEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertIncome(entry: IncomeEntryEntity)

    @Delete
    suspend fun deleteIncome(entry: IncomeEntryEntity)

    // Merchant Rules
    @Query("SELECT * FROM merchant_rules ORDER BY createdAtMillis DESC")
    fun observeMerchantRules(): Flow<List<MerchantRuleEntity>>

    @Query("SELECT * FROM merchant_rules")
    suspend fun getAllMerchantRules(): List<MerchantRuleEntity>

    @Query("SELECT * FROM merchant_rules WHERE keyword = :keyword LIMIT 1")
    suspend fun findMerchantRuleByKeyword(keyword: String): MerchantRuleEntity?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertMerchantRule(rule: MerchantRuleEntity)

    @Delete
    suspend fun deleteMerchantRule(rule: MerchantRuleEntity)

    // Recurring Expenses
    @Query("SELECT * FROM recurring_expenses ORDER BY dayOfMonth ASC")
    fun observeRecurringExpenses(): Flow<List<RecurringExpenseEntity>>

    @Query("SELECT * FROM recurring_expenses WHERE isActive = 1")
    suspend fun getActiveRecurringExpenses(): List<RecurringExpenseEntity>

    @Query("SELECT * FROM recurring_expenses")
    suspend fun getAllRecurringExpenses(): List<RecurringExpenseEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertRecurringExpense(item: RecurringExpenseEntity)

    @Update
    suspend fun updateRecurringExpense(item: RecurringExpenseEntity)

    @Delete
    suspend fun deleteRecurringExpense(item: RecurringExpenseEntity)

    // Bank Parse Rules
    @Query("SELECT * FROM bank_parse_rules")
    fun observeBankParseRules(): Flow<List<BankParseRuleEntity>>

    @Query("SELECT * FROM bank_parse_rules")
    suspend fun getAllBankParseRules(): List<BankParseRuleEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertBankParseRule(rule: BankParseRuleEntity)

    @Delete
    suspend fun deleteBankParseRule(rule: BankParseRuleEntity)
}
