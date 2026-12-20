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
 * Listens on-device to Google Wallet, Google Pay, Samsung Wallet, digital card/payment apps,
 * and bank/card payment notifications to automatically log expenses and income with zero cloud services.
 */
class WalletNotificationListenerService : NotificationListenerService() {

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    companion object {
        /**
         * Known mobile wallet, tap-to-pay, and digital card payment apps mapped to a clean display label.
         */
        private val WALLET_SOURCE_NAMES: Map<String, String> = mapOf(
            // Google Wallet & Google Pay
            "com.google.android.apps.walletnfcrel" to "Google Wallet",
            "com.google.android.apps.nbu.paisa.user" to "Google Pay",
            "com.google.android.apps.gmoney" to "Google Pay",
            // Samsung Wallet / Samsung Pay
            "com.samsung.android.spay" to "Samsung Wallet",
            "com.samsung.android.spaylite" to "Samsung Pay",
            "com.samsung.android.samsungpass" to "Samsung Wallet",
            // OEM & Wearable Wallets
            "com.huawei.wallet" to "Huawei Wallet",
            "com.mipay.wallet" to "Xiaomi Pay",
            "com.mipay.wallet.in" to "Xiaomi Pay",
            "com.garmin.android.apps.connectmobile" to "Garmin Pay",
            "com.fitbit.FitbitMobile" to "Fitbit Pay",
            // Digital Card & Payment Apps
            "com.curve.android" to "Curve",
            "com.imaginecurve.curve.prd" to "Curve",
            "com.revolut.revolut" to "Revolut",
            "com.transferwise.android" to "Wise",
            "com.monzo.android" to "Monzo",
            "com.starlingbank.android" to "Starling",
            "com.n26.android" to "N26",
            "com.chime.android" to "Chime",
            "com.paypal.android.p2pmobile" to "PayPal",
            "com.venmo" to "Venmo",
            "com.squareup.cash" to "Cash App",
            "com.klarna.android" to "Klarna",
            "com.phonepe.app" to "PhonePe",
            "net.one97.paytm" to "Paytm"
        )

        /**
         * Google Play Services posts NFC Tap & Pay notifications on many Android devices;
         * handled as Google Pay only when the text clearly looks like a payment notification.
         */
        private const val GMS_PACKAGE = "com.google.android.gms"

        /**
         * Chat/social apps that should not trigger generic card-alert auto-logging
         * unless the user explicitly added a custom BankParseRule.
         */
        private val IGNORED_CHAT_PACKAGES = setOf(
            "com.whatsapp",
            "com.whatsapp.w4b",
            "org.telegram.messenger",
            "org.telegram.messenger.web",
            "com.discord",
            "com.facebook.orca",
            "com.instagram.android",
            "com.snapchat.android",
            "com.twitter.android",
            "com.Slack",
            "com.microsoft.teams"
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
        if (sbn.isOngoing) return

        val extras = sbn.notification.extras
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString().orEmpty().trim()
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString().orEmpty().trim()
        val bodyText = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString().orEmpty().trim()
        val subText = extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString().orEmpty().trim()
        val textLines = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)
            ?.mapNotNull { it?.toString()?.trim()?.takeIf { line -> line.isNotEmpty() } }
            ?.joinToString(" ")
            .orEmpty()

        val primaryText = when {
            bigText.isNotBlank() -> bigText
            textLines.isNotBlank() -> textLines
            else -> bodyText
        }
        val combined = listOf(title, primaryText, subText)
            .filter { it.isNotBlank() }
            .distinct()
            .joinToString(" — ")
        if (combined.isBlank()) return

        // Simple 10-second deduplication window for updated notifications
        val now = System.currentTimeMillis()
        val fingerprint = "${sbn.packageName}|$combined"
        if (fingerprint == lastFingerprint && (now - lastFingerprintTime) < 10_000L) return
        lastFingerprint = fingerprint
        lastFingerprintTime = now

        val pkg = sbn.packageName
        val knownWalletSource = WALLET_SOURCE_NAMES[pkg]
        val isGmsTapToPay = pkg == GMS_PACKAGE && BankMessageParser.looksLikeCardPaymentNotification(title, primaryText)
        val walletSourceLabel = knownWalletSource ?: if (isGmsTapToPay) "Google Pay" else null
        val isWalletApp = walletSourceLabel != null

        scope.launch {
            val prefsManager = PreferencesManager(applicationContext)
            val prefs = prefsManager.currentPreferences()
            if (!prefs.autoLogEnabled) return@launch

            val db = OpenExpenseDatabase.getInstance(applicationContext)
            val dao = db.dao()
            OpenExpenseDatabase.seedDefaultsIfNeeded(dao)
            ExchangeRateService.loadCachedRates(prefsManager)

            val rules = dao.getAllBankParseRules()
            val parsed = BankMessageParser.parse(
                message = combined,
                rules = rules,
                homeCurrency = prefs.currencyCode,
                notificationTitle = title
            ) ?: return@launch

            val matchedCustomRule = parsed.matchedRule != null
            if (!matchedCustomRule) {
                if (BankMessageParser.isNonTransactionNoise(combined)) return@launch

                if (!isWalletApp) {
                    // Generic card / bank payment notification support (opt-in toggle, default ON)
                    if (!prefs.autoLogCardAlerts) return@launch
                    if (pkg in IGNORED_CHAT_PACKAGES) return@launch
                    if (parsed.detectedCurrency == null) return@launch
                    if (!BankMessageParser.looksLikeCardPaymentNotification(title, primaryText)) return@launch
                }
            }

            val homeCurrency = prefs.currencyCode
            val foreignCurrency = parsed.detectedCurrency
                ?.takeIf { !it.equals(homeCurrency, ignoreCase = true) }
            val finalAmount = if (foreignCurrency != null) {
                ExchangeRateService.convert(parsed.amount, foreignCurrency, homeCurrency)
            } else {
                parsed.amount
            }

            val rawCardHint = parsed.extractedCardName
                ?: subText.takeIf { it.isNotBlank() && it.length <= 32 }

            if (parsed.isIncome) {
                val matchedCard = parsed.matchedRule?.cardId?.let { id ->
                    dao.getAllCards().firstOrNull { it.id == id }
                } ?: CategorizationEngine.matchCard(rawCardHint, dao)

                dao.upsertIncome(
                    IncomeEntryEntity(
                        amount = finalAmount,
                        source = parsed.merchant,
                        accountLabel = matchedCard?.name ?: parsed.matchedRule?.name ?: walletSourceLabel.orEmpty(),
                        note = walletSourceLabel ?: "Auto-logged",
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
                } ?: CategorizationEngine.matchCard(rawCardHint, dao)
                    ?: CategorizationEngine.matchCard(title, dao)

                if (!rawCardHint.isNullOrBlank()) {
                    prefsManager.recordDiscoveredCard(rawCardHint)
                }

                val category = CategorizationEngine.matchCategory(
                    merchant = parsed.merchant,
                    overrideName = parsed.matchedRule?.defaultCategoryName,
                    card = matchedCard,
                    dao = dao
                )

                val sourceNote = walletSourceLabel ?: parsed.matchedRule?.name ?: "Card Payment"

                dao.upsertExpense(
                    ExpenseEntity(
                        amount = finalAmount,
                        merchant = parsed.merchant,
                        note = sourceNote,
                        cardName = matchedCard?.name ?: rawCardHint,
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
