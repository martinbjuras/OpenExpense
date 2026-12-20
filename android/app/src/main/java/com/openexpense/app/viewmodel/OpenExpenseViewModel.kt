package com.openexpense.app.viewmodel

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import com.openexpense.app.data.AppAppearance
import com.openexpense.app.data.OpenExpenseDatabase
import com.openexpense.app.data.PreferencesManager
import com.openexpense.app.data.UserPreferences
import com.openexpense.app.data.dao.OpenExpenseDao
import com.openexpense.app.data.entities.BankParseRuleEntity
import com.openexpense.app.data.entities.CardEntity
import com.openexpense.app.data.entities.CategoryEntity
import com.openexpense.app.data.entities.ExpenseEntity
import com.openexpense.app.data.entities.IncomeEntryEntity
import com.openexpense.app.data.entities.MerchantRuleEntity
import com.openexpense.app.data.entities.RecurringExpenseEntity
import com.openexpense.app.service.BankMessageParser
import com.openexpense.app.service.CSVImportResult
import com.openexpense.app.service.CSVImporter
import com.openexpense.app.service.CategorizationEngine
import com.openexpense.app.service.CurrencyMigrationService
import com.openexpense.app.service.ExchangeRateService
import com.openexpense.app.service.RecurringService
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

sealed interface CardFilter {
    data object All : CardFilter
    data class Specific(val cardId: String) : CardFilter
    data object Unassigned : CardFilter
}

enum class DateRangePreset(val label: String) {
    SINGLE_MONTH("Month"),
    THREE_MONTHS("3 Months"),
    SIX_MONTHS("6 Months"),
    ONE_YEAR("1 Year"),
    ALL_TIME("All Time")
}

data class DateRangeFilter(
    val preset: DateRangePreset = DateRangePreset.SINGLE_MONTH,
    val anchorYear: Int = Calendar.getInstance().get(Calendar.YEAR),
    val anchorMonth: Int = Calendar.getInstance().get(Calendar.MONTH) // 0-based
) {
    val isSingleMonth: Boolean get() = preset == DateRangePreset.SINGLE_MONTH

    fun title(): String {
        val cal = Calendar.getInstance().apply {
            set(Calendar.YEAR, anchorYear)
            set(Calendar.MONTH, anchorMonth)
            set(Calendar.DAY_OF_MONTH, 1)
        }
        return when (preset) {
            DateRangePreset.SINGLE_MONTH -> SimpleDateFormat("MMM yyyy", Locale.getDefault()).format(cal.time)
            DateRangePreset.THREE_MONTHS -> "Last 3M"
            DateRangePreset.SIX_MONTHS -> "Last 6M"
            DateRangePreset.ONE_YEAR -> "Last 1Y"
            DateRangePreset.ALL_TIME -> "All Time"
        }
    }

    fun stepMonth(delta: Int): DateRangeFilter {
        val cal = Calendar.getInstance().apply {
            set(Calendar.YEAR, anchorYear)
            set(Calendar.MONTH, anchorMonth)
            set(Calendar.DAY_OF_MONTH, 1)
            add(Calendar.MONTH, delta)
        }
        return copy(
            preset = DateRangePreset.SINGLE_MONTH,
            anchorYear = cal.get(Calendar.YEAR),
            anchorMonth = cal.get(Calendar.MONTH)
        )
    }

    fun contains(dateMillis: Long): Boolean {
        if (preset == DateRangePreset.ALL_TIME) return true
        val startCal = Calendar.getInstance().apply {
            set(Calendar.YEAR, anchorYear)
            set(Calendar.MONTH, anchorMonth)
            set(Calendar.DAY_OF_MONTH, 1)
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val endCal = (startCal.clone() as Calendar).apply {
            add(Calendar.MONTH, 1)
        }

        val rangeStart = when (preset) {
            DateRangePreset.SINGLE_MONTH -> startCal.timeInMillis
            DateRangePreset.THREE_MONTHS -> (endCal.clone() as Calendar).apply { add(Calendar.MONTH, -3) }.timeInMillis
            DateRangePreset.SIX_MONTHS -> (endCal.clone() as Calendar).apply { add(Calendar.MONTH, -6) }.timeInMillis
            DateRangePreset.ONE_YEAR -> (endCal.clone() as Calendar).apply { add(Calendar.YEAR, -1) }.timeInMillis
            DateRangePreset.ALL_TIME -> Long.MIN_VALUE
        }
        return dateMillis in rangeStart until endCal.timeInMillis
    }
}

data class AppUiState(
    val expenses: List<ExpenseEntity> = emptyList(),
    val income: List<IncomeEntryEntity> = emptyList(),
    val categories: List<CategoryEntity> = emptyList(),
    val cards: List<CardEntity> = emptyList(),
    val merchantRules: List<MerchantRuleEntity> = emptyList(),
    val recurringExpenses: List<RecurringExpenseEntity> = emptyList(),
    val bankParseRules: List<BankParseRuleEntity> = emptyList(),
    val discoveredWalletCards: List<String> = emptyList(),
    val prefs: UserPreferences = UserPreferences()
)

class OpenExpenseViewModel(
    private val dao: OpenExpenseDao,
    private val prefsManager: PreferencesManager
) : ViewModel() {

    private val _dateRange = MutableStateFlow(DateRangeFilter())
    val dateRange: StateFlow<DateRangeFilter> = _dateRange.asStateFlow()

    private val _spendingCategoryFilter = MutableStateFlow<String?>(null)
    val spendingCategoryFilter: StateFlow<String?> = _spendingCategoryFilter.asStateFlow()

    private val _spendingCardFilter = MutableStateFlow<CardFilter>(CardFilter.All)
    val spendingCardFilter: StateFlow<CardFilter> = _spendingCardFilter.asStateFlow()

    val uiState: StateFlow<AppUiState> = combine(
        combine(
            dao.observeExpenses(),
            dao.observeIncome(),
            dao.observeCategories(),
            dao.observeCards()
        ) { expenses, income, categories, cards ->
            Quad(expenses, income, categories, cards)
        },
        combine(
            dao.observeMerchantRules(),
            dao.observeRecurringExpenses(),
            dao.observeBankParseRules(),
            prefsManager.discoveredCardsFlow,
            prefsManager.preferencesFlow
        ) { rules, recurring, bankRules, discovered, prefs ->
            Quint(rules, recurring, bankRules, discovered, prefs)
        }
    ) { first, second ->
        AppUiState(
            expenses = first.a,
            income = first.b,
            categories = first.c,
            cards = first.d,
            merchantRules = second.a,
            recurringExpenses = second.b,
            bankParseRules = second.c,
            discoveredWalletCards = second.d,
            prefs = second.e
        )
    }.stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), AppUiState())

    init {
        viewModelScope.launch {
            OpenExpenseDatabase.seedDefaultsIfNeeded(dao)
            ExchangeRateService.refreshRatesIfNeeded(prefsManager)
            val home = prefsManager.currentPreferences().currencyCode
            RecurringService.processDueRecurringExpenses(dao, home)
        }
    }

    fun onAppResumed() {
        viewModelScope.launch {
            val home = prefsManager.currentPreferences().currencyCode
            RecurringService.processDueRecurringExpenses(dao, home)
        }
    }

    // Navigation / filters
    fun updateDateRange(range: DateRangeFilter) { _dateRange.value = range }
    fun setSpendingCategoryFilter(categoryId: String?) { _spendingCategoryFilter.value = categoryId }
    fun setSpendingCardFilter(filter: CardFilter) { _spendingCardFilter.value = filter }

    // Preferences
    fun setAppearance(appearance: AppAppearance) = viewModelScope.launch { prefsManager.setAppearance(appearance) }
    fun setCurrencyCode(code: String) = viewModelScope.launch { prefsManager.setCurrencyCode(code) }
    fun changeCurrencyCode(newCode: String, convertExisting: Boolean) = viewModelScope.launch {
        val oldCode = prefsManager.currentPreferences().currencyCode
        if (convertExisting && !oldCode.equals(newCode, ignoreCase = true)) {
            CurrencyMigrationService.migrateAll(oldCode, newCode, dao, prefsManager)
        }
        prefsManager.setCurrencyCode(newCode)
    }
    fun setMonthlyBudgetEnabled(enabled: Boolean) = viewModelScope.launch { prefsManager.setMonthlyBudgetEnabled(enabled) }
    fun setMonthlyBudgetAmount(amount: Double) = viewModelScope.launch { prefsManager.setMonthlyBudgetAmount(amount) }
    fun setExcludeRecurring(exclude: Boolean) = viewModelScope.launch { prefsManager.setExcludeRecurring(exclude) }
    fun setOverviewCardsExpanded(expanded: Boolean) = viewModelScope.launch { prefsManager.setOverviewCardsExpanded(expanded) }
    fun setHasCompletedOnboarding(done: Boolean) = viewModelScope.launch { prefsManager.setHasCompletedOnboarding(done) }
    fun setAutoLogEnabled(enabled: Boolean) = viewModelScope.launch { prefsManager.setAutoLogEnabled(enabled) }
    fun setAutoLogCardAlerts(enabled: Boolean) = viewModelScope.launch { prefsManager.setAutoLogCardAlerts(enabled) }
    fun setNotifyOnAutoLog(enabled: Boolean) = viewModelScope.launch { prefsManager.setNotifyOnAutoLog(enabled) }
    fun forceRefreshRates() = viewModelScope.launch { ExchangeRateService.refreshRatesIfNeeded(prefsManager, force = true) }

    // Expenses
    fun saveExpense(
        amount: Double,
        merchant: String,
        dateMillis: Long,
        note: String,
        categoryId: String?,
        cardId: String?,
        isRecurring: Boolean,
        foreignCurrency: String?,
        rememberRule: Boolean = false,
        existingId: String? = null,
        customConvertedAmount: Double? = null
    ) = viewModelScope.launch {
        val homeCurrency = prefsManager.currentPreferences().currencyCode
        val isForeign = !foreignCurrency.isNullOrBlank() && !foreignCurrency.equals(homeCurrency, ignoreCase = true)
        val homeAmount = if (isForeign) {
            customConvertedAmount?.takeIf { it > 0.0 }
                ?: ExchangeRateService.convert(amount, foreignCurrency!!, homeCurrency)
        } else {
            amount
        }
        val existingExpense = existingId?.let { id -> dao.getAllExpenses().firstOrNull { it.id == id } }
        val card = cardId?.let { id -> dao.getAllCards().firstOrNull { it.id == id } }
        val resolvedCategory = categoryId?.let { id -> dao.getAllCategories().firstOrNull { it.id == id } }
            ?: CategorizationEngine.matchCategory(merchant, card = card, dao = dao)

        val entity = ExpenseEntity(
            id = existingId ?: java.util.UUID.randomUUID().toString(),
            amount = homeAmount,
            merchant = merchant.trim().ifEmpty { "Expense" },
            dateMillis = dateMillis,
            note = note.trim(),
            cardName = card?.name ?: existingExpense?.cardName,
            isAutoLogged = existingExpense?.isAutoLogged ?: false,
            isRecurring = isRecurring,
            originalAmount = if (isForeign) amount else null,
            originalCurrency = if (isForeign) foreignCurrency?.uppercase() else null,
            categoryId = resolvedCategory?.id,
            cardId = card?.id
        )
        dao.upsertExpense(entity)

        if (isRecurring && existingId == null) {
            val cal = Calendar.getInstance().apply { timeInMillis = dateMillis }
            dao.upsertRecurringExpense(
                RecurringExpenseEntity(
                    title = entity.merchant,
                    amount = amount,
                    currencyCode = if (isForeign) foreignCurrency?.uppercase() else null,
                    dayOfMonth = cal.get(Calendar.DAY_OF_MONTH),
                    note = entity.note,
                    isActive = true,
                    lastLoggedMonthKey = RecurringService.monthKey(dateMillis),
                    categoryId = resolvedCategory?.id,
                    cardId = card?.id
                )
            )
        }

        if (rememberRule && resolvedCategory != null && entity.merchant.isNotBlank()) {
            CategorizationEngine.learnRule(entity.merchant, resolvedCategory.name, dao)
        }
    }

    fun deleteExpense(expense: ExpenseEntity) = viewModelScope.launch { dao.deleteExpense(expense) }

    // Income
    fun saveIncome(
        amount: Double,
        source: String,
        accountLabel: String,
        dateMillis: Long,
        note: String,
        cardId: String?,
        foreignCurrency: String?,
        existingId: String? = null,
        customConvertedAmount: Double? = null
    ) = viewModelScope.launch {
        val homeCurrency = prefsManager.currentPreferences().currencyCode
        val isForeign = !foreignCurrency.isNullOrBlank() && !foreignCurrency.equals(homeCurrency, ignoreCase = true)
        val homeAmount = if (isForeign) {
            customConvertedAmount?.takeIf { it > 0.0 }
                ?: ExchangeRateService.convert(amount, foreignCurrency!!, homeCurrency)
        } else {
            amount
        }

        dao.upsertIncome(
            IncomeEntryEntity(
                id = existingId ?: java.util.UUID.randomUUID().toString(),
                amount = homeAmount,
                source = source.trim().ifEmpty { "Income" },
                accountLabel = accountLabel.trim(),
                dateMillis = dateMillis,
                note = note.trim(),
                originalAmount = if (isForeign) amount else null,
                originalCurrency = if (isForeign) foreignCurrency?.uppercase() else null,
                cardId = cardId
            )
        )
    }

    fun deleteIncome(entry: IncomeEntryEntity) = viewModelScope.launch { dao.deleteIncome(entry) }

    // Cards
    fun saveCard(card: CardEntity) = viewModelScope.launch { dao.upsertCard(card) }
    fun deleteCard(card: CardEntity) = viewModelScope.launch { dao.deleteCard(card) }
    fun removeDiscoveredWalletCard(name: String) = viewModelScope.launch { prefsManager.removeDiscoveredCard(name) }

    // Categories
    fun saveCategory(category: CategoryEntity) = viewModelScope.launch { dao.upsertCategory(category) }
    fun deleteCategory(category: CategoryEntity) = viewModelScope.launch { dao.deleteCategory(category) }

    // Merchant rules
    fun saveMerchantRule(keyword: String, categoryName: String) = viewModelScope.launch {
        CategorizationEngine.learnRule(keyword, categoryName, dao)
    }
    fun deleteMerchantRule(rule: MerchantRuleEntity) = viewModelScope.launch { dao.deleteMerchantRule(rule) }

    // Recurring
    fun saveRecurringExpense(item: RecurringExpenseEntity) = viewModelScope.launch {
        dao.upsertRecurringExpense(item)
        val home = prefsManager.currentPreferences().currencyCode
        RecurringService.processDueRecurringExpenses(dao, home)
    }
    fun deleteRecurringExpense(item: RecurringExpenseEntity) = viewModelScope.launch { dao.deleteRecurringExpense(item) }

    // Bank Parse Rules
    fun saveBankParseRule(rule: BankParseRuleEntity) = viewModelScope.launch { dao.upsertBankParseRule(rule) }
    fun deleteBankParseRule(rule: BankParseRuleEntity) = viewModelScope.launch { dao.deleteBankParseRule(rule) }

    // Simulate a Google Wallet / Bank notification locally
    fun simulateAutoLog(sampleMessage: String, onResult: (String) -> Unit) = viewModelScope.launch {
        val home = prefsManager.currentPreferences().currencyCode
        val rules = dao.getAllBankParseRules()
        val parsed = BankMessageParser.parse(sampleMessage, rules, home)
        if (parsed == null) {
            onResult("Could not extract an amount from that message.")
            return@launch
        }
        val foreign = parsed.detectedCurrency?.takeIf { !it.equals(home, ignoreCase = true) }
        val amount = if (foreign != null) ExchangeRateService.convert(parsed.amount, foreign, home) else parsed.amount
        val matchedCard = parsed.matchedRule?.cardId?.let { id ->
            dao.getAllCards().firstOrNull { it.id == id }
        } ?: CategorizationEngine.matchCard(parsed.extractedCardName, dao)

        if (!parsed.extractedCardName.isNullOrBlank()) {
            prefsManager.recordDiscoveredCard(parsed.extractedCardName)
        }

        if (parsed.isIncome) {
            dao.upsertIncome(
                IncomeEntryEntity(
                    amount = amount,
                    source = parsed.merchant,
                    accountLabel = matchedCard?.name ?: parsed.matchedRule?.name ?: "Bank",
                    note = "Simulated auto-log",
                    originalAmount = if (foreign != null) parsed.amount else null,
                    originalCurrency = foreign,
                    cardId = matchedCard?.id
                )
            )
            onResult("Logged income: ${parsed.merchant}")
        } else {
            val cat = CategorizationEngine.matchCategory(
                merchant = parsed.merchant,
                overrideName = parsed.matchedRule?.defaultCategoryName,
                card = matchedCard,
                dao = dao
            )
            dao.upsertExpense(
                ExpenseEntity(
                    amount = amount,
                    merchant = parsed.merchant,
                    note = "Simulated auto-log",
                    cardName = matchedCard?.name ?: parsed.extractedCardName,
                    isAutoLogged = true,
                    originalAmount = if (foreign != null) parsed.amount else null,
                    originalCurrency = foreign,
                    categoryId = cat?.id,
                    cardId = matchedCard?.id
                )
            )
            onResult("Logged ${parsed.merchant} → ${cat?.name ?: "Other"}")
        }
    }

    fun importCsvText(csvText: String, onResult: (CSVImportResult) -> Unit) = viewModelScope.launch {
        val result = CSVImporter.importCSV(csvText, dao)
        onResult(result)
    }

    class Factory(
        private val dao: OpenExpenseDao,
        private val prefsManager: PreferencesManager
    ) : ViewModelProvider.Factory {
        @Suppress("UNCHECKED_CAST")
        override fun <T : ViewModel> create(modelClass: Class<T>): T {
            return OpenExpenseViewModel(dao, prefsManager) as T
        }
    }
}

private data class Quad<A, B, C, D>(val a: A, val b: B, val c: C, val d: D)
private data class Quint<A, B, C, D, E>(val a: A, val b: B, val c: C, val d: D, val e: E)
