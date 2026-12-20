package com.openexpense.app.ui.settings

import android.content.Intent
import android.provider.Settings
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.Contactless
import androidx.compose.material.icons.rounded.Delete
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.openexpense.app.data.entities.BankParseRuleEntity
import com.openexpense.app.data.entities.CardEntity
import com.openexpense.app.data.entities.CategoryEntity
import com.openexpense.app.data.entities.RecurringExpenseEntity
import com.openexpense.app.service.CurrencyFormatter
import com.openexpense.app.service.WalletNotificationListenerService
import com.openexpense.app.ui.components.CategoryBadge
import com.openexpense.app.ui.components.MinimalCard
import com.openexpense.app.ui.theme.OETheme
import com.openexpense.app.ui.theme.parseHexColor
import com.openexpense.app.viewmodel.AppUiState
import com.openexpense.app.viewmodel.OpenExpenseViewModel

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SettingsSubSheet(
    sheetType: SettingsSheetType,
    uiState: AppUiState,
    viewModel: OpenExpenseViewModel,
    onDismiss: () -> Unit
) {
    val colors = OETheme.colors
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)

    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = sheetState,
        containerColor = colors.background
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 20.dp, vertical = 8.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            when (sheetType) {
                SettingsSheetType.AUTO_LOG -> AutoLogSetupContent(uiState, viewModel)
                SettingsSheetType.CARDS -> CardsManagerContent(uiState, viewModel)
                SettingsSheetType.CATEGORIES -> CategoriesManagerContent(uiState, viewModel)
                SettingsSheetType.MERCHANT_RULES -> MerchantRulesContent(uiState, viewModel)
                SettingsSheetType.RECURRING -> RecurringManagerContent(uiState, viewModel)
                SettingsSheetType.BANK_PARSER -> BankParserContent(uiState, viewModel)
            }
            Spacer(modifier = Modifier.height(24.dp))
        }
    }
}

@Composable
private fun AutoLogSetupContent(uiState: AppUiState, viewModel: OpenExpenseViewModel) {
    val colors = OETheme.colors
    val context = LocalContext.current
    val listenerActive = WalletNotificationListenerService.isEnabled(context)
    var sampleText by remember { mutableStateOf("Paid $6.50 at Starbucks using Main Card") }
    var simResult by remember { mutableStateOf<String?>(null) }

    Text("Wallet & Card Auto-Logging", color = colors.textPrimary, fontSize = 20.sp, fontWeight = FontWeight.Bold)
    Text(
        text = "Automatically capture Google Wallet, Google Pay, Samsung Wallet, Curve, Revolut, Wise, and card/bank payment notifications directly on-device with zero cloud servers.",
        color = colors.textSecondary,
        fontSize = 13.sp
    )

    MinimalCard(padding = 16.dp, cornerRadius = 18.dp) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Column(modifier = Modifier.weight(1f)) {
                Text("Auto-Logging Active", color = colors.textPrimary, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                Text(
                    if (listenerActive) "Notification access granted" else "Notification access not yet granted",
                    color = if (listenerActive) colors.accentPositive else colors.accentWarning,
                    fontSize = 12.sp
                )
            }
            Switch(
                checked = uiState.prefs.autoLogEnabled,
                onCheckedChange = { viewModel.setAutoLogEnabled(it) },
                colors = SwitchDefaults.colors(checkedTrackColor = colors.accentPositive)
            )
        }

        Spacer(modifier = Modifier.height(10.dp))
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Column(modifier = Modifier.weight(1f)) {
                Text("Capture card & bank alerts", color = colors.textPrimary, fontSize = 14.sp)
                Text(
                    "Also detect card purchase notifications from banking apps",
                    color = colors.textTertiary,
                    fontSize = 11.sp
                )
            }
            Switch(
                checked = uiState.prefs.autoLogCardAlerts,
                onCheckedChange = { viewModel.setAutoLogCardAlerts(it) },
                colors = SwitchDefaults.colors(checkedTrackColor = colors.accentPositive)
            )
        }

        Spacer(modifier = Modifier.height(10.dp))
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text("Confirmation notification", color = colors.textPrimary, fontSize = 14.sp)
            Switch(
                checked = uiState.prefs.notifyOnAutoLog,
                onCheckedChange = { viewModel.setNotifyOnAutoLog(it) },
                colors = SwitchDefaults.colors(checkedTrackColor = colors.accentPositive)
            )
        }

        Spacer(modifier = Modifier.height(12.dp))
        PrimaryActionButton(
            label = if (listenerActive) "Notification Listener Settings" else "Grant Notification Access",
            onClick = {
                context.startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
            }
        )
    }

    // Simulator
    MinimalCard(padding = 16.dp, cornerRadius = 18.dp) {
        Text("Test Auto-Log Simulator", color = colors.textPrimary, fontSize = 14.sp, fontWeight = FontWeight.Bold)
        Spacer(modifier = Modifier.height(8.dp))
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            listOf(
                "Google Pay" to "Paid £8.50 at Pret A Manger with Visa •••• 1234",
                "Card SMS" to "Card ending 4321 charged EGP 250.00 at Costa Coffee"
            ).forEach { (chipLabel, sample) ->
                Box(
                    modifier = Modifier
                        .clip(CircleShape)
                        .background(colors.surfaceElevated)
                        .clickable { sampleText = sample }
                        .padding(horizontal = 10.dp, vertical = 6.dp)
                ) {
                    Text(chipLabel, color = colors.textSecondary, fontSize = 11.sp, fontWeight = FontWeight.SemiBold)
                }
            }
        }
        Spacer(modifier = Modifier.height(8.dp))
        SimpleInput(value = sampleText, onValueChange = { sampleText = it }, placeholder = "Sample notification text")
        Spacer(modifier = Modifier.height(10.dp))
        PrimaryActionButton(
            label = "Simulate Transaction",
            onClick = {
                viewModel.simulateAutoLog(sampleText) { simResult = it }
            }
        )
        if (simResult != null) {
            Spacer(modifier = Modifier.height(8.dp))
            Text(simResult.orEmpty(), color = colors.accentPositive, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
        }
    }
}

@Composable
private fun CardsManagerContent(uiState: AppUiState, viewModel: OpenExpenseViewModel) {
    val colors = OETheme.colors
    var name by remember { mutableStateOf("") }
    var subtitle by remember { mutableStateOf("") }
    var walletMatch by remember { mutableStateOf("") }
    val palette = listOf("34D399", "3B82F6", "F59E0B", "EC4899", "8B5CF6", "F87171")
    var selectedHex by remember { mutableStateOf(palette.first()) }

    val unlinkedWalletCards = remember(uiState.discoveredWalletCards, uiState.cards) {
        uiState.discoveredWalletCards.filter { raw ->
            val lowered = raw.lowercase()
            uiState.cards.none { card ->
                val key = card.effectiveMatchKeyword
                key.isNotEmpty() && (lowered == key || lowered.contains(key) || key.contains(lowered))
            }
        }
    }

    Text("Cards & Accounts", color = colors.textPrimary, fontSize = 20.sp, fontWeight = FontWeight.Bold)
    Text(
        "Add your cards or accounts so you can classify spending by source and auto-match them when tapping Google Wallet.",
        color = colors.textSecondary,
        fontSize = 13.sp
    )

    if (unlinkedWalletCards.isNotEmpty()) {
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text(
                text = "DETECTED FROM GOOGLE WALLET",
                color = colors.textSecondary,
                fontSize = 11.sp,
                fontWeight = FontWeight.SemiBold,
                letterSpacing = 1.1.sp,
                modifier = Modifier.padding(start = 4.dp)
            )

            MinimalCard(padding = 0.dp, cornerRadius = 18.dp) {
                unlinkedWalletCards.forEachIndexed { idx, walletName ->
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 14.dp, vertical = 11.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.Contactless,
                            contentDescription = null,
                            tint = colors.accentPositive,
                            modifier = Modifier.size(16.dp)
                        )
                        Spacer(modifier = Modifier.width(10.dp))
                        Text(
                            text = walletName,
                            color = colors.textPrimary,
                            fontSize = 14.sp,
                            fontWeight = FontWeight.SemiBold,
                            modifier = Modifier.weight(1f)
                        )
                        Box(
                            modifier = Modifier
                                .clip(CircleShape)
                                .background(colors.buttonPrimaryBg)
                                .clickable {
                                    viewModel.saveCard(
                                        CardEntity(
                                            name = walletName,
                                            subtitle = "Imported from Google Wallet",
                                            walletMatch = walletName,
                                            colorHex = "34D399",
                                            sortOrder = uiState.cards.size
                                        )
                                    )
                                }
                                .padding(horizontal = 12.dp, vertical = 6.dp)
                        ) {
                            Text(
                                text = "Import",
                                color = colors.buttonPrimaryFg,
                                fontSize = 12.sp,
                                fontWeight = FontWeight.SemiBold
                            )
                        }
                        IconButton(
                            onClick = { viewModel.removeDiscoveredWalletCard(walletName) },
                            modifier = Modifier.size(28.dp)
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.Close,
                                contentDescription = "Dismiss",
                                tint = colors.textTertiary,
                                modifier = Modifier.size(15.dp)
                            )
                        }
                    }
                    if (idx < unlinkedWalletCards.lastIndex) {
                        HorizontalDivider(
                            color = colors.borderSubtle,
                            thickness = 0.8.dp,
                            modifier = Modifier.padding(start = 40.dp)
                        )
                    }
                }
            }
        }
    }

    MinimalCard(padding = 14.dp, cornerRadius = 18.dp) {
        SimpleInput(name, { name = it }, "Card name (e.g. Main Debit, Groceries)")
        Spacer(modifier = Modifier.height(8.dp))
        SimpleInput(subtitle, { subtitle = it }, "Optional subtitle (e.g. Everyday)")
        Spacer(modifier = Modifier.height(8.dp))
        SimpleInput(walletMatch, { walletMatch = it }, "Google Wallet match keyword (optional)")
        Spacer(modifier = Modifier.height(10.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            palette.forEach { hex ->
                Box(
                    modifier = Modifier
                        .size(if (selectedHex == hex) 28.dp else 22.dp)
                        .clip(CircleShape)
                        .background(parseHexColor(hex))
                        .clickable { selectedHex = hex }
                )
            }
        }
        Spacer(modifier = Modifier.height(12.dp))
        PrimaryActionButton(
            label = "Add Card",
            enabled = name.isNotBlank(),
            onClick = {
                viewModel.saveCard(
                    CardEntity(
                        name = name.trim(),
                        subtitle = subtitle.trim(),
                        walletMatch = walletMatch.trim(),
                        colorHex = selectedHex,
                        sortOrder = uiState.cards.size
                    )
                )
                name = ""
                subtitle = ""
                walletMatch = ""
            }
        )
    }

    if (uiState.cards.isNotEmpty()) {
        MinimalCard(padding = 0.dp, cornerRadius = 20.dp) {
            uiState.cards.forEachIndexed { idx, card ->
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 16.dp, vertical = 13.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Box(
                        modifier = Modifier
                            .width(4.dp)
                            .height(34.dp)
                            .clip(RoundedCornerShape(4.dp))
                            .background(parseHexColor(card.colorHex))
                    )
                    Spacer(modifier = Modifier.width(14.dp))
                    Column(modifier = Modifier.weight(1f)) {
                        Text(card.name, color = colors.textPrimary, fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
                        if (card.subtitle.isNotBlank()) {
                            Text(card.subtitle, color = colors.textSecondary, fontSize = 12.sp)
                        }
                    }
                    IconButton(onClick = { viewModel.deleteCard(card) }) {
                        Icon(Icons.Rounded.Delete, contentDescription = "Delete", tint = colors.textTertiary, modifier = Modifier.size(18.dp))
                    }
                }
                if (idx < uiState.cards.lastIndex) {
                    HorizontalDivider(
                        color = colors.borderSubtle,
                        thickness = 0.8.dp,
                        modifier = Modifier.padding(start = 34.dp)
                    )
                }
            }
        }
    }
}

@Composable
private fun CategoriesManagerContent(uiState: AppUiState, viewModel: OpenExpenseViewModel) {
    val colors = OETheme.colors
    var name by remember { mutableStateOf("") }
    val palette = listOf("F59E0B", "10B981", "3B82F6", "EC4899", "8B5CF6", "EF4444", "14B8A6")
    var selectedHex by remember { mutableStateOf(palette.first()) }

    Text("Categories", color = colors.textPrimary, fontSize = 20.sp, fontWeight = FontWeight.Bold)

    MinimalCard(padding = 14.dp, cornerRadius = 18.dp) {
        SimpleInput(name, { name = it }, "New category name")
        Spacer(modifier = Modifier.height(10.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            palette.forEach { hex ->
                Box(
                    modifier = Modifier
                        .size(if (selectedHex == hex) 28.dp else 22.dp)
                        .clip(CircleShape)
                        .background(parseHexColor(hex))
                        .clickable { selectedHex = hex }
                )
            }
        }
        Spacer(modifier = Modifier.height(12.dp))
        PrimaryActionButton(
            label = "Add Category",
            enabled = name.isNotBlank(),
            onClick = {
                viewModel.saveCategory(
                    CategoryEntity(
                        name = name.trim(),
                        icon = "ellipsis.circle.fill",
                        colorHex = selectedHex,
                        sortOrder = uiState.categories.size
                    )
                )
                name = ""
            }
        )
    }

    MinimalCard(padding = 0.dp, cornerRadius = 18.dp) {
        uiState.categories.forEachIndexed { idx, cat ->
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 14.dp, vertical = 10.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                CategoryBadge(iconKey = cat.icon, color = parseHexColor(cat.colorHex), size = 30.dp)
                Spacer(modifier = Modifier.width(10.dp))
                Text(cat.name, color = colors.textPrimary, fontSize = 14.sp, fontWeight = FontWeight.SemiBold, modifier = Modifier.weight(1f))
                if (!cat.isDefault) {
                    IconButton(onClick = { viewModel.deleteCategory(cat) }) {
                        Icon(Icons.Rounded.Delete, contentDescription = "Delete", tint = colors.accentDanger, modifier = Modifier.size(18.dp))
                    }
                }
            }
            if (idx < uiState.categories.lastIndex) HorizontalDivider(color = colors.borderSubtle, thickness = 0.8.dp)
        }
    }
}

@Composable
private fun MerchantRulesContent(uiState: AppUiState, viewModel: OpenExpenseViewModel) {
    val colors = OETheme.colors
    var keyword by remember { mutableStateOf("") }
    var categoryName by remember { mutableStateOf(uiState.categories.firstOrNull()?.name ?: "Food") }

    Text("Learned Merchant Rules", color = colors.textPrimary, fontSize = 20.sp, fontWeight = FontWeight.Bold)

    MinimalCard(padding = 14.dp, cornerRadius = 18.dp) {
        SimpleInput(keyword, { keyword = it }, "Merchant keyword (e.g. blue bottle)")
        Spacer(modifier = Modifier.height(8.dp))
        SimpleInput(categoryName, { categoryName = it }, "Category name (e.g. Coffee)")
        Spacer(modifier = Modifier.height(10.dp))
        PrimaryActionButton(
            label = "Save Rule",
            enabled = keyword.isNotBlank() && categoryName.isNotBlank(),
            onClick = {
                viewModel.saveMerchantRule(keyword, categoryName)
                keyword = ""
            }
        )
    }

    if (uiState.merchantRules.isNotEmpty()) {
        MinimalCard(padding = 0.dp, cornerRadius = 18.dp) {
            uiState.merchantRules.forEachIndexed { idx, rule ->
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 14.dp, vertical = 10.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text(rule.keyword, color = colors.textPrimary, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                        Text("→ ${rule.categoryName}", color = colors.textTertiary, fontSize = 12.sp)
                    }
                    IconButton(onClick = { viewModel.deleteMerchantRule(rule) }) {
                        Icon(Icons.Rounded.Delete, contentDescription = "Delete", tint = colors.accentDanger, modifier = Modifier.size(18.dp))
                    }
                }
                if (idx < uiState.merchantRules.lastIndex) HorizontalDivider(color = colors.borderSubtle, thickness = 0.8.dp)
            }
        }
    }
}

@Composable
private fun RecurringManagerContent(uiState: AppUiState, viewModel: OpenExpenseViewModel) {
    val colors = OETheme.colors
    var title by remember { mutableStateOf("") }
    var amountText by remember { mutableStateOf("") }
    var dayText by remember { mutableStateOf("1") }

    Text("Recurring Monthly Bills", color = colors.textPrimary, fontSize = 20.sp, fontWeight = FontWeight.Bold)

    MinimalCard(padding = 14.dp, cornerRadius = 18.dp) {
        SimpleInput(title, { title = it }, "Bill title (e.g. Rent, Spotify)")
        Spacer(modifier = Modifier.height(8.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            OutlinedTextField(
                value = amountText,
                onValueChange = { amountText = it.filter { c -> c.isDigit() || c == '.' } },
                placeholder = { Text("Amount", color = colors.textTertiary) },
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal),
                singleLine = true,
                shape = RoundedCornerShape(12.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    focusedContainerColor = colors.surfaceElevated,
                    unfocusedContainerColor = colors.surfaceElevated,
                    focusedBorderColor = colors.border,
                    unfocusedBorderColor = colors.borderSubtle,
                    focusedTextColor = colors.textPrimary,
                    unfocusedTextColor = colors.textPrimary
                ),
                modifier = Modifier.weight(1f)
            )
            OutlinedTextField(
                value = dayText,
                onValueChange = { dayText = it.filter { c -> c.isDigit() }.take(2) },
                placeholder = { Text("Day (1-31)", color = colors.textTertiary) },
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                singleLine = true,
                shape = RoundedCornerShape(12.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    focusedContainerColor = colors.surfaceElevated,
                    unfocusedContainerColor = colors.surfaceElevated,
                    focusedBorderColor = colors.border,
                    unfocusedBorderColor = colors.borderSubtle,
                    focusedTextColor = colors.textPrimary,
                    unfocusedTextColor = colors.textPrimary
                ),
                modifier = Modifier.width(105.dp)
            )
        }
        Spacer(modifier = Modifier.height(10.dp))
        val parsed = amountText.toDoubleOrNull() ?: 0.0
        PrimaryActionButton(
            label = "Add Recurring Bill",
            enabled = title.isNotBlank() && parsed > 0,
            onClick = {
                val day = (dayText.toIntOrNull() ?: 1).coerceIn(1, 31)
                viewModel.saveRecurringExpense(
                    RecurringExpenseEntity(
                        title = title.trim(),
                        amount = parsed,
                        dayOfMonth = day,
                        categoryId = uiState.categories.firstOrNull { it.name.equals("Bills", ignoreCase = true) }?.id
                    )
                )
                title = ""
                amountText = ""
            }
        )
    }

    if (uiState.recurringExpenses.isNotEmpty()) {
        MinimalCard(padding = 0.dp, cornerRadius = 18.dp) {
            uiState.recurringExpenses.forEachIndexed { idx, item ->
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 14.dp, vertical = 10.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text(item.title, color = colors.textPrimary, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                        Text(
                            "${CurrencyFormatter.format(item.amount, item.currencyCode ?: uiState.prefs.currencyCode)} • Day ${item.dayOfMonth}",
                            color = colors.textTertiary,
                            fontSize = 12.sp
                        )
                    }
                    IconButton(onClick = { viewModel.deleteRecurringExpense(item) }) {
                        Icon(Icons.Rounded.Delete, contentDescription = "Delete", tint = colors.accentDanger, modifier = Modifier.size(18.dp))
                    }
                }
                if (idx < uiState.recurringExpenses.lastIndex) HorizontalDivider(color = colors.borderSubtle, thickness = 0.8.dp)
            }
        }
    }
}

@Composable
private fun BankParserContent(uiState: AppUiState, viewModel: OpenExpenseViewModel) {
    val colors = OETheme.colors
    var name by remember { mutableStateOf("") }
    var trigger by remember { mutableStateOf("") }
    var isIncome by remember { mutableStateOf(false) }

    Text("Bank Notification Parser", color = colors.textPrimary, fontSize = 20.sp, fontWeight = FontWeight.Bold)
    Text(
        "Match notifications from any banking app by keyword. Amount and merchant are extracted automatically.",
        color = colors.textSecondary,
        fontSize = 13.sp
    )

    MinimalCard(padding = 14.dp, cornerRadius = 18.dp) {
        SimpleInput(name, { name = it }, "Rule name (e.g. Main Bank)")
        Spacer(modifier = Modifier.height(8.dp))
        SimpleInput(trigger, { trigger = it }, "Trigger keyword (e.g. card purchase, credited)")
        Spacer(modifier = Modifier.height(8.dp))
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text("Log as Income", color = colors.textPrimary, fontSize = 14.sp)
            Switch(
                checked = isIncome,
                onCheckedChange = { isIncome = it },
                colors = SwitchDefaults.colors(checkedTrackColor = colors.accentPositive)
            )
        }
        Spacer(modifier = Modifier.height(10.dp))
        PrimaryActionButton(
            label = "Add Parser Rule",
            enabled = name.isNotBlank() && trigger.isNotBlank(),
            onClick = {
                viewModel.saveBankParseRule(
                    BankParseRuleEntity(
                        name = name.trim(),
                        triggerKeyword = trigger.trim(),
                        isIncome = isIncome
                    )
                )
                name = ""
                trigger = ""
            }
        )
    }

    if (uiState.bankParseRules.isNotEmpty()) {
        MinimalCard(padding = 0.dp, cornerRadius = 18.dp) {
            uiState.bankParseRules.forEachIndexed { idx, rule ->
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 14.dp, vertical = 10.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text(rule.name, color = colors.textPrimary, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                        Text(
                            "Matches \"${rule.triggerKeyword}\" • ${if (rule.isIncome) "Income" else "Expense"}",
                            color = colors.textTertiary,
                            fontSize = 12.sp
                        )
                    }
                    IconButton(onClick = { viewModel.deleteBankParseRule(rule) }) {
                        Icon(Icons.Rounded.Delete, contentDescription = "Delete", tint = colors.accentDanger, modifier = Modifier.size(18.dp))
                    }
                }
                if (idx < uiState.bankParseRules.lastIndex) HorizontalDivider(color = colors.borderSubtle, thickness = 0.8.dp)
            }
        }
    }
}

@Composable
private fun SimpleInput(value: String, onValueChange: (String) -> Unit, placeholder: String) {
    val colors = OETheme.colors
    OutlinedTextField(
        value = value,
        onValueChange = onValueChange,
        placeholder = { Text(placeholder, color = colors.textTertiary, fontSize = 13.sp) },
        singleLine = true,
        shape = RoundedCornerShape(12.dp),
        colors = OutlinedTextFieldDefaults.colors(
            focusedContainerColor = colors.surfaceElevated,
            unfocusedContainerColor = colors.surfaceElevated,
            focusedBorderColor = colors.border,
            unfocusedBorderColor = colors.borderSubtle,
            focusedTextColor = colors.textPrimary,
            unfocusedTextColor = colors.textPrimary
        ),
        modifier = Modifier.fillMaxWidth()
    )
}

@Composable
private fun PrimaryActionButton(
    label: String,
    enabled: Boolean = true,
    onClick: () -> Unit
) {
    val colors = OETheme.colors
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .height(44.dp)
            .clip(RoundedCornerShape(12.dp))
            .background(if (enabled) colors.buttonPrimaryBg else colors.surfaceElevated)
            .clickable(enabled = enabled) { onClick() },
        contentAlignment = Alignment.Center
    ) {
        Text(
            text = label,
            color = if (enabled) colors.buttonPrimaryFg else colors.textTertiary,
            fontSize = 14.sp,
            fontWeight = FontWeight.SemiBold
        )
    }
}
