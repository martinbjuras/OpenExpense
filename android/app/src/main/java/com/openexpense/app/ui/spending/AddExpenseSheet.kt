package com.openexpense.app.ui.spending

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.runtime.LaunchedEffect
import java.util.Locale
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.openexpense.app.data.entities.ExpenseEntity
import com.openexpense.app.service.CurrencyFormatter
import com.openexpense.app.service.ExchangeRateService
import com.openexpense.app.ui.components.MinimalNumpad
import com.openexpense.app.ui.theme.OETheme
import com.openexpense.app.viewmodel.AppUiState

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun AddExpenseSheet(
    uiState: AppUiState,
    editingExpense: ExpenseEntity? = null,
    onDismiss: () -> Unit,
    onSave: (
        amount: Double,
        merchant: String,
        dateMillis: Long,
        note: String,
        categoryId: String?,
        cardId: String?,
        isRecurring: Boolean,
        foreignCurrency: String?,
        rememberRule: Boolean,
        existingId: String?,
        customConvertedAmount: Double?
    ) -> Unit,
    onDelete: ((ExpenseEntity) -> Unit)? = null
) {
    val colors = OETheme.colors
    val homeCurrency = uiState.prefs.currencyCode
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)

    var amountText by remember {
        mutableStateOf(
            when {
                editingExpense?.originalAmount != null -> editingExpense.originalAmount.toString()
                editingExpense != null -> editingExpense.amount.toString()
                else -> ""
            }
        )
    }
    var merchant by remember { mutableStateOf(editingExpense?.merchant ?: "") }
    var note by remember { mutableStateOf(editingExpense?.note ?: "") }
    var selectedCategoryId by remember {
        mutableStateOf(editingExpense?.categoryId ?: uiState.categories.firstOrNull()?.id)
    }
    var selectedCardId by remember { mutableStateOf(editingExpense?.cardId) }
    var isRecurring by remember { mutableStateOf(editingExpense?.isRecurring ?: false) }
    var rememberRule by remember { mutableStateOf(false) }
    var selectedCurrency by remember { mutableStateOf(editingExpense?.originalCurrency ?: homeCurrency) }
    var currencyMenuOpen by remember { mutableStateOf(false) }
    var convertedAmountText by remember {
        mutableStateOf(
            if (editingExpense != null) String.format(Locale.US, "%.2f", editingExpense.amount) else ""
        )
    }
    var isConvertedManuallyEdited by remember { mutableStateOf(false) }

    val parsedAmount = amountText.toDoubleOrNull() ?: 0.0
    val isForeign = !selectedCurrency.equals(homeCurrency, ignoreCase = true)

    LaunchedEffect(amountText, selectedCurrency) {
        if (isForeign && !isConvertedManuallyEdited && parsedAmount > 0.0) {
            val converted = ExchangeRateService.convert(parsedAmount, selectedCurrency, homeCurrency)
            convertedAmountText = String.format(Locale.US, "%.2f", converted)
        }
    }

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
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = if (editingExpense == null) "Add Expense" else "Edit Expense",
                    color = colors.textPrimary,
                    fontSize = 20.sp,
                    fontWeight = FontWeight.Bold
                )
                if (editingExpense != null && onDelete != null) {
                    TextButton(onClick = {
                        onDelete(editingExpense)
                        onDismiss()
                    }) {
                        Text("Delete", color = colors.accentDanger, fontWeight = FontWeight.SemiBold)
                    }
                }
            }

            // Amount display + currency selector
            Column(
                modifier = Modifier.fillMaxWidth(),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box {
                        Text(
                            text = selectedCurrency,
                            color = colors.textSecondary,
                            fontSize = 14.sp,
                            fontWeight = FontWeight.Bold,
                            modifier = Modifier
                                .clip(CircleShape)
                                .background(colors.surfaceElevated)
                                .clickable { currencyMenuOpen = true }
                                .padding(horizontal = 10.dp, vertical = 5.dp)
                        )
                        DropdownMenu(
                            expanded = currencyMenuOpen,
                            onDismissRequest = { currencyMenuOpen = false },
                            containerColor = colors.surfaceElevated
                        ) {
                            CurrencyFormatter.pickerCurrencies(selectedCurrency).forEach { (code, label) ->
                                DropdownMenuItem(
                                    text = { Text(label, color = colors.textPrimary) },
                                    onClick = {
                                        isConvertedManuallyEdited = false
                                        selectedCurrency = code
                                        currencyMenuOpen = false
                                    }
                                )
                            }
                        }
                    }
                    Spacer(modifier = Modifier.width(12.dp))
                    Text(
                        text = "${CurrencyFormatter.symbol(selectedCurrency)}${amountText.ifEmpty { "0" }}",
                        color = colors.textPrimary,
                        fontSize = 42.sp,
                        fontWeight = FontWeight.Bold
                    )
                }

                if (isForeign && parsedAmount > 0) {
                    val approx = ExchangeRateService.convert(parsedAmount, selectedCurrency, homeCurrency)
                    Text(
                        text = "≈ ${CurrencyFormatter.format(approx, homeCurrency)}",
                        color = colors.textSecondary,
                        fontSize = 12.sp
                    )
                }
            }

            if (editingExpense != null && isForeign) {
                OutlinedTextField(
                    value = convertedAmountText,
                    onValueChange = { next ->
                        convertedAmountText = next.filter { it.isDigit() || it == '.' }
                        isConvertedManuallyEdited = true
                    },
                    label = {
                        Text(
                            "In $homeCurrency (${CurrencyFormatter.symbol(homeCurrency)}) — edit if bank FX differed",
                            color = colors.textSecondary,
                            fontSize = 12.sp
                        )
                    },
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal),
                    singleLine = true,
                    shape = RoundedCornerShape(14.dp),
                    colors = OutlinedTextFieldDefaults.colors(
                        focusedContainerColor = colors.surface,
                        unfocusedContainerColor = colors.surface,
                        focusedBorderColor = colors.border,
                        unfocusedBorderColor = colors.borderSubtle,
                        focusedTextColor = colors.textPrimary,
                        unfocusedTextColor = colors.textPrimary
                    ),
                    modifier = Modifier.fillMaxWidth()
                )
            }

            // Merchant & Note
            OutlinedTextField(
                value = merchant,
                onValueChange = { merchant = it },
                placeholder = { Text("Merchant (e.g. Starbucks, Groceries)", color = colors.textTertiary) },
                singleLine = true,
                shape = RoundedCornerShape(14.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    focusedContainerColor = colors.surface,
                    unfocusedContainerColor = colors.surface,
                    focusedBorderColor = colors.border,
                    unfocusedBorderColor = colors.borderSubtle,
                    focusedTextColor = colors.textPrimary,
                    unfocusedTextColor = colors.textPrimary
                ),
                modifier = Modifier.fillMaxWidth()
            )

            // Categories
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                uiState.categories.forEach { cat ->
                    FilterChipPill(
                        label = cat.name,
                        selected = selectedCategoryId == cat.id,
                        onClick = { selectedCategoryId = cat.id }
                    )
                }
            }

            // Cards (if any)
            if (uiState.cards.isNotEmpty()) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .horizontalScroll(rememberScrollState()),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    FilterChipPill(
                        label = "No Card",
                        selected = selectedCardId == null,
                        onClick = { selectedCardId = null }
                    )
                    uiState.cards.forEach { card ->
                        FilterChipPill(
                            label = card.name,
                            selected = selectedCardId == card.id,
                            onClick = { selectedCardId = card.id }
                        )
                    }
                }
            }

            // Note
            OutlinedTextField(
                value = note,
                onValueChange = { note = it },
                placeholder = { Text("Optional note", color = colors.textTertiary) },
                singleLine = true,
                shape = RoundedCornerShape(14.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    focusedContainerColor = colors.surface,
                    unfocusedContainerColor = colors.surface,
                    focusedBorderColor = colors.border,
                    unfocusedBorderColor = colors.borderSubtle,
                    focusedTextColor = colors.textPrimary,
                    unfocusedTextColor = colors.textPrimary
                ),
                modifier = Modifier.fillMaxWidth()
            )

            // Toggles
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text("Monthly recurring", color = colors.textPrimary, fontSize = 14.sp)
                Switch(
                    checked = isRecurring,
                    onCheckedChange = { isRecurring = it },
                    colors = SwitchDefaults.colors(checkedTrackColor = colors.accentPositive)
                )
            }

            if (editingExpense != null) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text("Remember category for merchant", color = colors.textPrimary, fontSize = 14.sp)
                    Switch(
                        checked = rememberRule,
                        onCheckedChange = { rememberRule = it },
                        colors = SwitchDefaults.colors(checkedTrackColor = colors.accentPositive)
                    )
                }
            }

            // Custom Numpad
            MinimalNumpad(value = amountText, onValueChange = { amountText = it })

            // Save Button
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(52.dp)
                    .clip(RoundedCornerShape(16.dp))
                    .background(if (parsedAmount > 0) colors.buttonPrimaryBg else colors.surfaceElevated)
                    .clickable(enabled = parsedAmount > 0) {
                        onSave(
                            parsedAmount,
                            merchant,
                            editingExpense?.dateMillis ?: System.currentTimeMillis(),
                            note,
                            selectedCategoryId,
                            selectedCardId,
                            isRecurring,
                            if (isForeign) selectedCurrency else null,
                            rememberRule,
                            editingExpense?.id,
                            if (editingExpense != null && isForeign) convertedAmountText.toDoubleOrNull() else null
                        )
                        onDismiss()
                    },
                contentAlignment = Alignment.Center
            ) {
                Text(
                    text = if (editingExpense == null) "Save Expense" else "Update Expense",
                    color = if (parsedAmount > 0) colors.buttonPrimaryFg else colors.textTertiary,
                    fontSize = 16.sp,
                    fontWeight = FontWeight.Bold
                )
            }

            Spacer(modifier = Modifier.height(16.dp))
        }
    }
}
