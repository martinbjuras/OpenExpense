package com.openexpense.app.service

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import com.openexpense.app.data.OpenExpenseDatabase
import com.openexpense.app.data.PreferencesManager
import com.openexpense.app.data.entities.ExpenseEntity
import com.openexpense.app.data.entities.IncomeEntryEntity
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch

/**
 * Listens on-device to Google Wallet / Google Pay and bank notifications to automatically
 * log expenses and income with zero cloud services or manual Shortcuts setup.
 */
class WalletNotificationListenerService : NotificationListenerService() {

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    companion object {
        private val WALLET_PACKAGES = setOf(
            "com.google.android.apps.walletnfcrel",
            "com.google.android.apps.nbu.paisa.user",
            "com.samsung.android.spay"
        )

        private var lastFingerprint: String = ""
        private var lastFingerprintTime: Long = 0L

        fun isEnabled(context: Context): Boolean {
            val flat = Settings.Secure.getString(
                context.contentResolver,
                "enabled_notification_listeners"
            ) ?: return false
            val target = ComponentName(context, WalletNotificationListenerService::class.java).flattenToString()
            return flat.split(":").any { it.equals(target, ignoreCase = true) }
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        if (sbn.packageName == packageName) return

        val extras = sbn.notification.extras
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString().orEmpty()
        val text = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()
            ?: extras.getCharSequence(Notification.EXTRA_TEXT)?.toString().orEmpty()
        val combined = listOf(title, text).filter { it.isNotBlank() }.joinToString(" — ")
        if (combined.isBlank()) return

        // Simple 10-second deduplication window for updated notifications
        val now = System.currentTimeMillis()
        val fingerprint = "${sbn.packageName}|$combined"
        if (fingerprint == lastFingerprint && (now - lastFingerprintTime) < 10_000L) return
        lastFingerprint = fingerprint
        lastFingerprintTime = now

        val isWalletApp = sbn.packageName in WALLET_PACKAGES

        scope.launch {
            val prefsManager = PreferencesManager(applicationContext)
            val prefs = prefsManager.currentPreferences()
            if (!prefs.autoLogEnabled) return@launch

            val db = OpenExpenseDatabase.getInstance(applicationContext)
            val dao = db.dao()
            OpenExpenseDatabase.seedDefaultsIfNeeded(dao)
            ExchangeRateService.loadCachedRates(prefsManager)

            val rules = dao.getAllBankParseRules()
            val parsed = BankMessageParser.parse(combined, rules, prefs.currencyCode) ?: return@launch

            // Only process if from a known Wallet app OR matched a user-configured BankParseRule
            if (!isWalletApp && parsed.matchedRule == null) return@launch

            val homeCurrency = prefs.currencyCode
            val foreignCurrency = parsed.detectedCurrency
                ?.takeIf { !it.equals(homeCurrency, ignoreCase = true) }
            val finalAmount = if (foreignCurrency != null) {
                ExchangeRateService.convert(parsed.amount, foreignCurrency, homeCurrency)
            } else {
                parsed.amount
            }

            if (parsed.isIncome) {
                val matchedCard = parsed.matchedRule?.cardId?.let { id ->
                    dao.getAllCards().firstOrNull { it.id == id }
                }
                dao.upsertIncome(
                    IncomeEntryEntity(
                        amount = finalAmount,
                        source = parsed.merchant,
                        accountLabel = matchedCard?.name ?: parsed.matchedRule?.name.orEmpty(),
                        note = "Auto-logged",
                        originalAmount = if (foreignCurrency != null) parsed.amount else null,
                        originalCurrency = foreignCurrency,
                        cardId = matchedCard?.id
                    )
                )
                if (prefs.notifyOnAutoLog) {
                    NotificationHelper.sendAutoLogConfirmation(
                        applicationContext,
                        "Income Logged: ${CurrencyFormatter.format(finalAmount, homeCurrency, showSign = true)}",
                        parsed.merchant
                    )
                }
            } else {
                val matchedCard = parsed.matchedRule?.cardId?.let { id ->
                    dao.getAllCards().firstOrNull { it.id == id }
                } ?: CategorizationEngine.matchCard(title, dao)

                if (isWalletApp && title.isNotBlank()) {
                    prefsManager.recordDiscoveredCard(title)
                }

                val category = CategorizationEngine.matchCategory(
                    merchant = parsed.merchant,
                    overrideName = parsed.matchedRule?.defaultCategoryName,
                    card = matchedCard,
                    dao = dao
                )

                dao.upsertExpense(
                    ExpenseEntity(
                        amount = finalAmount,
                        merchant = parsed.merchant,
                        note = if (isWalletApp) "Google Wallet" else "Auto-logged",
                        cardName = matchedCard?.name ?: title.takeIf { isWalletApp && it.isNotBlank() },
                        isAutoLogged = true,
                        originalAmount = if (foreignCurrency != null) parsed.amount else null,
                        originalCurrency = foreignCurrency,
                        categoryId = category?.id,
                        cardId = matchedCard?.id
                    )
                )

                if (prefs.notifyOnAutoLog) {
                    NotificationHelper.sendAutoLogConfirmation(
                        applicationContext,
                        "Logged ${CurrencyFormatter.format(finalAmount, homeCurrency)} at ${parsed.merchant}",
                        category?.name ?: "Other"
                    )
                }
            }
        }
    }
}
