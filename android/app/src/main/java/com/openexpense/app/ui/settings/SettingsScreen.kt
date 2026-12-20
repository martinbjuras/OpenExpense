package com.openexpense.app.ui.settings

import android.content.Intent
import android.provider.Settings
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Autorenew
import androidx.compose.material.icons.rounded.Category
import androidx.compose.material.icons.rounded.ChevronRight
import androidx.compose.material.icons.rounded.Contactless
import androidx.compose.material.icons.rounded.CreditCard
import androidx.compose.material.icons.rounded.Download
import androidx.compose.material.icons.rounded.Rule
import androidx.compose.material.icons.rounded.School
import androidx.compose.material.icons.rounded.Sms
import androidx.compose.material.icons.rounded.Upload
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.openexpense.app.data.AppAppearance
import com.openexpense.app.service.CurrencyFormatter
import com.openexpense.app.service.DataExporter
import com.openexpense.app.service.WalletNotificationListenerService
import com.openexpense.app.ui.components.CategoryBadgeIcon
import com.openexpense.app.ui.components.MinimalCard
import com.openexpense.app.ui.theme.OETheme
import com.openexpense.app.viewmodel.AppUiState
import com.openexpense.app.viewmodel.OpenExpenseViewModel

enum class SettingsSheetType {
    AUTO_LOG,
    CARDS,
    CATEGORIES,
    MERCHANT_RULES,
    RECURRING,
    BANK_PARSER
}

@Composable
fun SettingsScreen(
    uiState: AppUiState,
    viewModel: OpenExpenseViewModel,
    onOpenSheet: (SettingsSheetType) -> Unit,
    onReplayTutorial: () -> Unit
) {
    val colors = OETheme.colors
    val context = LocalContext.current
    val prefs = uiState.prefs
    val listenerActive = remember { WalletNotificationListenerService.isEnabled(context) }

    var currencyMenuOpen by remember { mutableStateOf(false) }
    var pendingCurrencyCode by remember { mutableStateOf<String?>(null) }
    var budgetText by remember(prefs.monthlyBudgetAmount) {
        mutableStateOf(prefs.monthlyBudgetAmount.toInt().toString())
    }
    var statusBanner by remember { mutableStateOf<String?>(null) }

    val csvPicker = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.OpenDocument()
    ) { uri ->
        if (uri != null) {
            runCatching {
                context.contentResolver.openInputStream(uri)?.bufferedReader()?.use { it.readText() }
            }.getOrNull()?.let { text ->
                viewModel.importCsvText(text) { res ->
                    statusBanner = "Imported ${res.importedExpenses} expenses, ${res.importedIncome} income (${res.skippedRows} skipped)"
                }
            }
        }
    }

    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .background(colors.background),
        contentPadding = PaddingValues(start = 20.dp, end = 20.dp, top = 16.dp, bottom = 120.dp),
        verticalArrangement = Arrangement.spacedBy(18.dp)
    ) {
        item {
            Text(
                text = "Settings",
                color = colors.textPrimary,
                fontSize = 28.sp,
                fontWeight = FontWeight.Bold
            )
        }

        if (statusBanner != null) {
            item {
                MinimalCard(padding = 14.dp, cornerRadius = 16.dp) {
                    Text(
                        text = statusBanner.orEmpty(),
                        color = colors.accentPositive,
                        fontSize = 13.sp,
                        fontWeight = FontWeight.Medium
                    )
                }
            }
        }

        // Google Wallet & Bank Auto-Logging Card
        item {
            MinimalCard(
                padding = 16.dp,
                cornerRadius = 20.dp,
                modifier = Modifier.clickable { onOpenSheet(SettingsSheetType.AUTO_LOG) }
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    CategoryBadgeIcon(
                        icon = Icons.Rounded.Contactless,
                        color = Color(0xFF8B5CF6),
                        size = 40.dp
                    )
                    Spacer(modifier = Modifier.width(12.dp))
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            text = "Wallet & Card Auto-Logging",
                            color = colors.textPrimary,
                            fontSize = 15.sp,
                            fontWeight = FontWeight.Bold
                        )
                        Text(
                            text = if (listenerActive) "Google Pay, Wallet & card alerts active"
                            else "Tap to enable automatic tap-to-pay & card logging",
                            color = if (listenerActive) colors.accentPositive else colors.textSecondary,
                            fontSize = 12.sp
                        )
                    }
                    Icon(
                        imageVector = Icons.Rounded.ChevronRight,
                        contentDescription = null,
                        tint = colors.textTertiary
                    )
                }
            }
        }

        // Appearance & Currency
        item {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                SectionLabel("APPEARANCE & CURRENCY")
                MinimalCard(padding = 16.dp, cornerRadius = 20.dp) {
                    Text(
                        text = "Theme",
                        color = colors.textPrimary,
                        fontSize = 14.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                    Spacer(modifier = Modifier.height(10.dp))
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(CircleShape)
                            .background(colors.surfaceElevated)
                            .padding(4.dp),
                        horizontalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        AppAppearance.entries.forEach { mode ->
                            val selected = prefs.appearance == mode
                            Box(
                                modifier = Modifier
                                    .weight(1f)
                                    .clip(CircleShape)
                                    .background(if (selected) colors.buttonPrimaryBg else Color.Transparent)
                                    .clickable { viewModel.setAppearance(mode) }
                                    .padding(vertical = 8.dp),
                                contentAlignment = Alignment.Center
                            ) {
                                Text(
                                    text = mode.title,
                                    color = if (selected) colors.buttonPrimaryFg else colors.textSecondary,
                                    fontSize = 13.sp,
                                    fontWeight = FontWeight.SemiBold
                                )
                            }
                        }
                    }

                    Spacer(modifier = Modifier.height(14.dp))
                    HorizontalDivider(color = colors.borderSubtle, thickness = 0.8.dp)
                    Spacer(modifier = Modifier.height(12.dp))

                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable { currencyMenuOpen = true },
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Column {
                            Text(
                                text = "Home Currency",
                                color = colors.textPrimary,
                                fontSize = 14.sp,
                                fontWeight = FontWeight.SemiBold
                            )
                            Text(
                                text = "Offline-first daily FX conversion",
                                color = colors.textTertiary,
                                fontSize = 11.sp
                            )
                        }
                        Box {
                            Text(
                                text = "${prefs.currencyCode} (${CurrencyFormatter.symbol(prefs.currencyCode)})",
                                color = colors.textSecondary,
                                fontSize = 14.sp,
                                fontWeight = FontWeight.SemiBold
                            )
                            DropdownMenu(
                                expanded = currencyMenuOpen,
                                onDismissRequest = { currencyMenuOpen = false },
                                containerColor = colors.surfaceElevated
                            ) {
                                CurrencyFormatter.pickerCurrencies(prefs.currencyCode).forEach { (code, label) ->
                                    DropdownMenuItem(
                                        text = { Text(label, color = colors.textPrimary) },
                                        onClick = {
                                            currencyMenuOpen = false
                                            if (!code.equals(prefs.currencyCode, ignoreCase = true)) {
                                                val hasData = uiState.expenses.isNotEmpty() ||
                                                    uiState.income.isNotEmpty() ||
                                                    uiState.recurringExpenses.isNotEmpty()
                                                if (hasData) {
                                                    pendingCurrencyCode = code
                                                } else {
                                                    viewModel.changeCurrencyCode(code, convertExisting = true)
                                                }
                                            }
                                        }
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }

        // Monthly Budget
        item {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                SectionLabel("MONTHLY BUDGET")
                MinimalCard(padding = 16.dp, cornerRadius = 20.dp) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Column {
                            Text(
                                text = "Enable Monthly Target",
                                color = colors.textPrimary,
                                fontSize = 14.sp,
                                fontWeight = FontWeight.SemiBold
                            )
                            Text(
                                text = "Show progress bar on Overview",
                                color = colors.textTertiary,
                                fontSize = 11.sp
                            )
                        }
                        Switch(
                            checked = prefs.monthlyBudgetEnabled,
                            onCheckedChange = { viewModel.setMonthlyBudgetEnabled(it) },
                            colors = SwitchDefaults.colors(checkedTrackColor = colors.accentPositive)
                        )
                    }

                    if (prefs.monthlyBudgetEnabled) {
                        Spacer(modifier = Modifier.height(12.dp))
                        OutlinedTextField(
                            value = budgetText,
                            onValueChange = { next ->
                                budgetText = next.filter { it.isDigit() || it == '.' }
                                budgetText.toDoubleOrNull()?.takeIf { it > 0 }?.let {
                                    viewModel.setMonthlyBudgetAmount(it)
                                }
                            },
                            label = { Text("Monthly target (${prefs.currencyCode})", color = colors.textSecondary) },
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal),
                            singleLine = true,
                            shape = RoundedCornerShape(14.dp),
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
                }
            }
        }

        // Organization & Automation
        item {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                SectionLabel("MANAGE")
                MinimalCard(padding = 0.dp, cornerRadius = 20.dp) {
                    SettingsRow(
                        icon = Icons.Rounded.CreditCard,
                        accent = Color(0xFF3B82F6),
                        title = "Cards & Accounts",
                        subtitle = "${uiState.cards.size} configured",
                        onClick = { onOpenSheet(SettingsSheetType.CARDS) }
                    )
                    RowDivider()
                    SettingsRow(
                        icon = Icons.Rounded.Category,
                        accent = Color(0xFFF59E0B),
                        title = "Categories",
                        subtitle = "${uiState.categories.size} categories",
                        onClick = { onOpenSheet(SettingsSheetType.CATEGORIES) }
                    )
                    RowDivider()
                    SettingsRow(
                        icon = Icons.Rounded.Autorenew,
                        accent = Color(0xFF10B981),
                        title = "Recurring Bills",
                        subtitle = "${uiState.recurringExpenses.count { it.isActive }} active monthly",
                        onClick = { onOpenSheet(SettingsSheetType.RECURRING) }
                    )
                    RowDivider()
                    SettingsRow(
                        icon = Icons.Rounded.Rule,
                        accent = Color(0xFFEC4899),
                        title = "Merchant Rules",
                        subtitle = "${uiState.merchantRules.size} learned rules",
                        onClick = { onOpenSheet(SettingsSheetType.MERCHANT_RULES) }
                    )
                    RowDivider()
                    SettingsRow(
                        icon = Icons.Rounded.Sms,
                        accent = Color(0xFF8B5CF6),
                        title = "Bank Notification Parser",
                        subtitle = "${uiState.bankParseRules.size} custom rules",
                        onClick = { onOpenSheet(SettingsSheetType.BANK_PARSER) }
                    )
                }
            }
        }

        // Data & Privacy
        item {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                SectionLabel("YOUR DATA (100% ON-DEVICE)")
                MinimalCard(padding = 0.dp, cornerRadius = 20.dp) {
                    SettingsRow(
                        icon = Icons.Rounded.Upload,
                        accent = colors.accentPositive,
                        title = "Export CSV",
                        subtitle = "Share spreadsheet backup",
                        onClick = {
                            val csv = DataExporter.makeCSV(
                                uiState.expenses,
                                uiState.income,
                                uiState.categories.associateBy { it.id },
                                uiState.cards.associateBy { it.id }
                            )
                            DataExporter.shareFile(context, csv, "OpenExpense_Export.csv", "text/csv")
                        }
                    )
                    RowDivider()
                    SettingsRow(
                        icon = Icons.Rounded.Upload,
                        accent = Color(0xFF3B82F6),
                        title = "Export JSON",
                        subtitle = "Full structured backup",
                        onClick = {
                            val json = DataExporter.makeJSON(
                                uiState.expenses,
                                uiState.income,
                                uiState.categories.associateBy { it.id },
                                uiState.cards.associateBy { it.id },
                                prefs.currencyCode
                            )
                            DataExporter.shareFile(context, json, "OpenExpense_Export.json", "application/json")
                        }
                    )
                    RowDivider()
                    SettingsRow(
                        icon = Icons.Rounded.Download,
                        accent = Color(0xFFF59E0B),
                        title = "Import CSV",
                        subtitle = "Import from bank or wallet CSV",
                        onClick = { csvPicker.launch(arrayOf("text/*", "text/csv", "application/octet-stream")) }
                    )
                    RowDivider()
                    SettingsRow(
                        icon = Icons.Rounded.School,
                        accent = colors.textSecondary,
                        title = "Replay Quick Tour",
                        subtitle = "Walk through OpenExpense features",
                        onClick = onReplayTutorial
                    )
                }
            }
        }

        item {
            Text(
                text = "OpenExpense • Zero sign-up, zero cloud, zero tracking.",
                color = colors.textTertiary,
                fontSize = 11.sp,
                modifier = Modifier.padding(horizontal = 4.dp)
            )
        }
    }

    pendingCurrencyCode?.let { nextCode ->
        AlertDialog(
            onDismissRequest = { pendingCurrencyCode = null },
            containerColor = colors.surface,
            title = {
                Text(
                    text = "Switch Currency to $nextCode?",
                    color = colors.textPrimary,
                    fontWeight = FontWeight.Bold
                )
            },
            text = {
                Text(
                    text = "Convert your existing ${prefs.currencyCode} entries to $nextCode using current exchange rates (keeping their original ${prefs.currencyCode} amounts), or only change the display symbol?",
                    color = colors.textSecondary,
                    fontSize = 14.sp
                )
            },
            confirmButton = {
                Column(horizontalAlignment = Alignment.End) {
                    TextButton(onClick = {
                        viewModel.changeCurrencyCode(nextCode, convertExisting = true)
                        pendingCurrencyCode = null
                    }) {
                        Text("Convert Existing Data", color = colors.accentPositive, fontWeight = FontWeight.SemiBold)
                    }
                    TextButton(onClick = {
                        viewModel.changeCurrencyCode(nextCode, convertExisting = false)
                        pendingCurrencyCode = null
                    }) {
                        Text("Change Symbol Only", color = colors.textPrimary)
                    }
                }
            },
            dismissButton = {
                TextButton(onClick = { pendingCurrencyCode = null }) {
                    Text("Cancel", color = colors.textSecondary)
                }
            }
        )
    }
}

@Composable
private fun SectionLabel(text: String) {
    val colors = OETheme.colors
    Text(
        text = text,
        color = colors.textSecondary,
        fontSize = 11.sp,
        fontWeight = FontWeight.SemiBold,
        letterSpacing = 1.1.sp,
        modifier = Modifier.padding(horizontal = 2.dp)
    )
}

@Composable
private fun RowDivider() {
    HorizontalDivider(
        color = OETheme.colors.borderSubtle,
        thickness = 0.8.dp,
        modifier = Modifier.padding(start = 60.dp)
    )
}

@Composable
private fun SettingsRow(
    icon: ImageVector,
    accent: Color,
    title: String,
    subtitle: String,
    onClick: () -> Unit
) {
    val colors = OETheme.colors
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clickable { onClick() }
            .padding(horizontal = 14.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        CategoryBadgeIcon(icon = icon, color = accent, size = 34.dp)
        Spacer(modifier = Modifier.width(12.dp))
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = title,
                color = colors.textPrimary,
                fontSize = 14.sp,
                fontWeight = FontWeight.SemiBold
            )
            Text(
                text = subtitle,
                color = colors.textTertiary,
                fontSize = 11.sp
            )
        }
        Icon(
            imageVector = Icons.Rounded.ChevronRight,
            contentDescription = null,
            tint = colors.textTertiary,
            modifier = Modifier.size(18.dp)
        )
    }
}
