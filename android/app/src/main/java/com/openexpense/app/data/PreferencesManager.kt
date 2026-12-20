package com.openexpense.app.data

import android.content.Context
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.doublePreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.longPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map
import java.util.Currency
import java.util.Locale

private val Context.dataStore: DataStore<Preferences> by preferencesDataStore(name = "openexpense_prefs")

enum class AppAppearance(val key: String, val title: String) {
    SYSTEM("system", "System"),
    DARK("dark", "Dark"),
    LIGHT("light", "Light");

    companion object {
        fun fromKey(key: String?): AppAppearance =
            entries.firstOrNull { it.key == key } ?: DARK
    }
}

data class UserPreferences(
    val appearance: AppAppearance = AppAppearance.DARK,
    val currencyCode: String = defaultLocaleCurrency(),
    val monthlyBudgetEnabled: Boolean = false,
    val monthlyBudgetAmount: Double = 1500.0,
    val excludeRecurringFromMonthly: Boolean = false,
    val overviewCardsExpanded: Boolean = true,
    val hasCompletedOnboarding: Boolean = false,
    val autoLogEnabled: Boolean = true,
    val autoLogCardAlerts: Boolean = true,
    val notifyOnAutoLog: Boolean = true
) {
    companion object {
        fun defaultLocaleCurrency(): String =
            runCatching { Currency.getInstance(Locale.getDefault()).currencyCode }.getOrDefault("USD")
    }
}

class PreferencesManager(private val context: Context) {
    private object Keys {
        val APPEARANCE = stringPreferencesKey("appAppearance")
        val CURRENCY_CODE = stringPreferencesKey("selectedCurrencyCode")
        val MONTHLY_BUDGET_ENABLED = booleanPreferencesKey("monthlyBudgetEnabled")
        val MONTHLY_BUDGET_AMOUNT = doublePreferencesKey("monthlyBudgetAmount")
        val EXCLUDE_RECURRING = booleanPreferencesKey("excludeRecurringFromMonthly")
        val OVERVIEW_CARDS_EXPANDED = booleanPreferencesKey("overviewCardsExpanded")
        val HAS_COMPLETED_ONBOARDING = booleanPreferencesKey("hasCompletedOnboarding")
        val AUTO_LOG_ENABLED = booleanPreferencesKey("autoLogEnabled")
        val AUTO_LOG_CARD_ALERTS = booleanPreferencesKey("autoLogCardAlerts")
        val NOTIFY_ON_AUTO_LOG = booleanPreferencesKey("notifyOnAutoLog")
        val CACHED_RATES_JSON = stringPreferencesKey("cachedExchangeRatesJson")
        val CACHED_RATES_UPDATED_AT = longPreferencesKey("cachedExchangeRatesUpdatedAt")
        val DISCOVERED_WALLET_CARDS = stringPreferencesKey("discoveredWalletCards")
    }

    val preferencesFlow: Flow<UserPreferences> = context.dataStore.data.map { prefs ->
        UserPreferences(
            appearance = AppAppearance.fromKey(prefs[Keys.APPEARANCE]),
            currencyCode = prefs[Keys.CURRENCY_CODE]?.takeIf { it.isNotBlank() }
                ?: UserPreferences.defaultLocaleCurrency(),
            monthlyBudgetEnabled = prefs[Keys.MONTHLY_BUDGET_ENABLED] ?: false,
            monthlyBudgetAmount = prefs[Keys.MONTHLY_BUDGET_AMOUNT] ?: 1500.0,
            excludeRecurringFromMonthly = prefs[Keys.EXCLUDE_RECURRING] ?: false,
            overviewCardsExpanded = prefs[Keys.OVERVIEW_CARDS_EXPANDED] ?: true,
            hasCompletedOnboarding = prefs[Keys.HAS_COMPLETED_ONBOARDING] ?: false,
            autoLogEnabled = prefs[Keys.AUTO_LOG_ENABLED] ?: true,
            autoLogCardAlerts = prefs[Keys.AUTO_LOG_CARD_ALERTS] ?: true,
            notifyOnAutoLog = prefs[Keys.NOTIFY_ON_AUTO_LOG] ?: true
        )
    }

    suspend fun currentPreferences(): UserPreferences = preferencesFlow.first()

    suspend fun setAppearance(appearance: AppAppearance) {
        context.dataStore.edit { it[Keys.APPEARANCE] = appearance.key }
    }

    suspend fun setCurrencyCode(code: String) {
        context.dataStore.edit { it[Keys.CURRENCY_CODE] = code }
    }

    suspend fun setMonthlyBudgetEnabled(enabled: Boolean) {
        context.dataStore.edit { it[Keys.MONTHLY_BUDGET_ENABLED] = enabled }
    }

    suspend fun setMonthlyBudgetAmount(amount: Double) {
        context.dataStore.edit { it[Keys.MONTHLY_BUDGET_AMOUNT] = amount }
    }

    suspend fun setExcludeRecurring(exclude: Boolean) {
        context.dataStore.edit { it[Keys.EXCLUDE_RECURRING] = exclude }
    }

    suspend fun setOverviewCardsExpanded(expanded: Boolean) {
        context.dataStore.edit { it[Keys.OVERVIEW_CARDS_EXPANDED] = expanded }
    }

    suspend fun setHasCompletedOnboarding(completed: Boolean) {
        context.dataStore.edit { it[Keys.HAS_COMPLETED_ONBOARDING] = completed }
    }

    suspend fun setAutoLogEnabled(enabled: Boolean) {
        context.dataStore.edit { it[Keys.AUTO_LOG_ENABLED] = enabled }
    }

    suspend fun setAutoLogCardAlerts(enabled: Boolean) {
        context.dataStore.edit { it[Keys.AUTO_LOG_CARD_ALERTS] = enabled }
    }

    suspend fun setNotifyOnAutoLog(enabled: Boolean) {
        context.dataStore.edit { it[Keys.NOTIFY_ON_AUTO_LOG] = enabled }
    }

    suspend fun getCachedRates(): Pair<String?, Long> {
        val prefs = context.dataStore.data.first()
        return prefs[Keys.CACHED_RATES_JSON] to (prefs[Keys.CACHED_RATES_UPDATED_AT] ?: 0L)
    }

    suspend fun saveCachedRates(json: String, timestampMillis: Long) {
        context.dataStore.edit {
            it[Keys.CACHED_RATES_JSON] = json
            it[Keys.CACHED_RATES_UPDATED_AT] = timestampMillis
        }
    }

    suspend fun recordDiscoveredCard(cardName: String) {
        val cleaned = cardName.trim()
        if (cleaned.isEmpty()) return
        context.dataStore.edit { prefs ->
            val current = prefs[Keys.DISCOVERED_WALLET_CARDS]
                ?.split("|")
                ?.filter { it.isNotBlank() }
                ?.toMutableSet()
                ?: mutableSetOf()
            current.add(cleaned)
            prefs[Keys.DISCOVERED_WALLET_CARDS] = current.joinToString("|")
        }
    }

    suspend fun removeDiscoveredCard(cardName: String) {
        context.dataStore.edit { prefs ->
            val current = prefs[Keys.DISCOVERED_WALLET_CARDS]
                ?.split("|")
                ?.filter { it.isNotBlank() && !it.equals(cardName, ignoreCase = true) }
                ?: emptyList()
            prefs[Keys.DISCOVERED_WALLET_CARDS] = current.joinToString("|")
        }
    }

    val discoveredCardsFlow: Flow<List<String>> = context.dataStore.data.map { prefs ->
        prefs[Keys.DISCOVERED_WALLET_CARDS]
            ?.split("|")
            ?.filter { it.isNotBlank() }
            ?.sorted()
            ?: emptyList()
    }
}
