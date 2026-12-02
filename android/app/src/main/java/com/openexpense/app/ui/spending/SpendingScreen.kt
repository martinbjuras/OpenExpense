package com.openexpense.app.ui.spending

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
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
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Autorenew
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.ReceiptLong
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.openexpense.app.data.entities.ExpenseEntity
import com.openexpense.app.service.CurrencyFormatter
import com.openexpense.app.ui.components.CategoryBadge
import com.openexpense.app.ui.components.DateRangeSwitcher
import com.openexpense.app.ui.components.MinimalCard
import com.openexpense.app.ui.components.MinimalEmptyState
import com.openexpense.app.ui.theme.OETheme
import com.openexpense.app.ui.theme.parseHexColor
import com.openexpense.app.viewmodel.AppUiState
import com.openexpense.app.viewmodel.CardFilter
import com.openexpense.app.viewmodel.DateRangeFilter
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

@Composable
fun SpendingScreen(
    uiState: AppUiState,
    dateRange: DateRangeFilter,
    selectedCategoryId: String?,
    cardFilter: CardFilter,
    onDateRangeChange: (DateRangeFilter) -> Unit,
    onCategoryFilterChange: (String?) -> Unit,
    onCardFilterChange: (CardFilter) -> Unit,
    onExpenseClick: (ExpenseEntity) -> Unit
) {
    val colors = OETheme.colors
    val currency = uiState.prefs.currencyCode
    var searchQuery by remember { mutableStateOf("") }

    val categoriesById = remember(uiState.categories) { uiState.categories.associateBy { it.id } }
    val cardsById = remember(uiState.cards) { uiState.cards.associateBy { it.id } }

    val filtered = remember(uiState.expenses, dateRange, selectedCategoryId, cardFilter, searchQuery) {
        uiState.expenses.filter { exp ->
            if (!dateRange.contains(exp.dateMillis)) return@filter false
            if (selectedCategoryId != null && exp.categoryId != selectedCategoryId) return@filter false
            when (cardFilter) {
                CardFilter.All -> Unit
                CardFilter.Unassigned -> if (exp.cardId != null) return@filter false
                is CardFilter.Specific -> if (exp.cardId != cardFilter.cardId) return@filter false
            }
            if (searchQuery.isNotBlank()) {
                val q = searchQuery.trim().lowercase()
                val matchesMerchant = exp.merchant.lowercase().contains(q)
                val matchesNote = exp.note.lowercase().contains(q)
                val matchesCat = exp.categoryId?.let { categoriesById[it]?.name?.lowercase()?.contains(q) } == true
                if (!matchesMerchant && !matchesNote && !matchesCat) return@filter false
            }
            true
        }
    }

    val dayFormat = remember { SimpleDateFormat("EEE, MMM d", Locale.getDefault()) }
    val groupedByDay = remember(filtered) {
        filtered.groupBy { dayFormat.format(Date(it.dateMillis)) }
    }
    val totalFiltered = filtered.sumOf { it.amount }

    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .background(colors.background),
        contentPadding = PaddingValues(start = 20.dp, end = 20.dp, top = 16.dp, bottom = 120.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        // Header
        item {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column {
                    Text(
                        text = "Spending",
                        color = colors.textPrimary,
                        fontSize = 28.sp,
                        fontWeight = FontWeight.Bold
                    )
                    Text(
                        text = CurrencyFormatter.format(totalFiltered, currency),
                        color = colors.textSecondary,
                        fontSize = 13.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                }
                DateRangeSwitcher(range = dateRange, onRangeChange = onDateRangeChange)
            }
        }

        // Search Bar
        item {
            OutlinedTextField(
                value = searchQuery,
                onValueChange = { searchQuery = it },
                placeholder = { Text("Search merchant, note, category…", color = colors.textTertiary, fontSize = 14.sp) },
                leadingIcon = { Icon(Icons.Rounded.Search, contentDescription = null, tint = colors.textTertiary) },
                trailingIcon = {
                    if (searchQuery.isNotEmpty()) {
                        Icon(
                            imageVector = Icons.Rounded.Close,
                            contentDescription = "Clear",
                            tint = colors.textSecondary,
                            modifier = Modifier.clickable { searchQuery = "" }
                        )
                    }
                },
                singleLine = true,
                shape = RoundedCornerShape(16.dp),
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

        // Card filter chips (when cards exist or filter is active)
        if (uiState.cards.isNotEmpty() || cardFilter != CardFilter.All) {
            item {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .horizontalScroll(rememberScrollState()),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    FilterChipPill(
                        label = "All Cards",
                        selected = cardFilter == CardFilter.All,
                        onClick = { onCardFilterChange(CardFilter.All) }
                    )
                    uiState.cards.forEach { card ->
                        FilterChipPill(
                            label = card.name,
                            selected = cardFilter is CardFilter.Specific && cardFilter.cardId == card.id,
                            onClick = { onCardFilterChange(CardFilter.Specific(card.id)) }
                        )
                    }
                    FilterChipPill(
                        label = "Unassigned",
                        selected = cardFilter == CardFilter.Unassigned,
                        onClick = { onCardFilterChange(CardFilter.Unassigned) }
                    )
                }
            }
        }

        // Category filter chips
        item {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                FilterChipPill(
                    label = "All",
                    selected = selectedCategoryId == null,
                    onClick = { onCategoryFilterChange(null) }
                )
                uiState.categories.forEach { cat ->
                    FilterChipPill(
                        label = cat.name,
                        selected = selectedCategoryId == cat.id,
                        onClick = {
                            onCategoryFilterChange(if (selectedCategoryId == cat.id) null else cat.id)
                        }
                    )
                }
            }
        }

        if (filtered.isEmpty()) {
            item {
                MinimalEmptyState(
                    icon = Icons.Rounded.ReceiptLong,
                    title = "No expenses yet",
                    subtitle = "Tap + below to log an expense in 2 seconds."
                )
            }
        } else {
            groupedByDay.forEach { (dayLabel, items) ->
                item(key = dayLabel) {
                    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(horizontal = 4.dp),
                            horizontalArrangement = Arrangement.SpaceBetween
                        ) {
                            Text(
                                text = dayLabel.uppercase(),
                                color = colors.textTertiary,
                                fontSize = 11.sp,
                                fontWeight = FontWeight.SemiBold,
                                letterSpacing = 0.8.sp
                            )
                            Text(
                                text = CurrencyFormatter.format(items.sumOf { it.amount }, currency),
                                color = colors.textTertiary,
                                fontSize = 11.sp,
                                fontWeight = FontWeight.SemiBold
                            )
                        }

                        MinimalCard(padding = 0.dp, cornerRadius = 20.dp) {
                            items.forEachIndexed { idx, exp ->
                                val cat = exp.categoryId?.let { categoriesById[it] }
                                val cardLabel = exp.cardId?.let { cardsById[it]?.name } ?: exp.cardName
                                val catColor = parseHexColor(cat?.colorHex ?: "71717A")

                                Row(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .clickable { onExpenseClick(exp) }
                                        .padding(horizontal = 14.dp, vertical = 12.dp),
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    CategoryBadge(
                                        iconKey = cat?.icon ?: "ellipsis.circle.fill",
                                        color = catColor,
                                        size = 36.dp
                                    )
                                    Spacer(modifier = Modifier.width(12.dp))
                                    Column(modifier = Modifier.weight(1f)) {
                                        Row(verticalAlignment = Alignment.CenterVertically) {
                                            Text(
                                                text = exp.merchant,
                                                color = colors.textPrimary,
                                                fontSize = 14.sp,
                                                fontWeight = FontWeight.SemiBold,
                                                maxLines = 1,
                                                overflow = TextOverflow.Ellipsis
                                            )
                                            if (exp.isRecurring) {
                                                Spacer(modifier = Modifier.width(6.dp))
                                                Icon(
                                                    imageVector = Icons.Rounded.Autorenew,
                                                    contentDescription = "Recurring",
                                                    tint = colors.textTertiary,
                                                    modifier = Modifier.size(13.dp)
                                                )
                                            }
                                        }
                                        val subtitleParts = buildList {
                                            add(cat?.name ?: "Other")
                                            if (!cardLabel.isNullOrBlank()) add(cardLabel)
                                            if (exp.isAutoLogged) add("Auto")
                                        }
                                        Text(
                                            text = subtitleParts.joinToString(" • "),
                                            color = colors.textTertiary,
                                            fontSize = 11.sp,
                                            maxLines = 1,
                                            overflow = TextOverflow.Ellipsis
                                        )
                                    }

                                    Column(horizontalAlignment = Alignment.End) {
                                        Text(
                                            text = CurrencyFormatter.format(exp.amount, currency),
                                            color = colors.textPrimary,
                                            fontSize = 14.sp,
                                            fontWeight = FontWeight.Bold
                                        )
                                        if (exp.originalAmount != null && !exp.originalCurrency.isNullOrBlank()) {
                                            Text(
                                                text = CurrencyFormatter.format(exp.originalAmount, exp.originalCurrency),
                                                color = colors.textTertiary,
                                                fontSize = 10.sp
                                            )
                                        }
                                    }
                                }

                                if (idx < items.lastIndex) {
                                    HorizontalDivider(
                                        color = colors.borderSubtle,
                                        thickness = 0.8.dp,
                                        modifier = Modifier.padding(start = 62.dp)
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
fun FilterChipPill(
    label: String,
    selected: Boolean,
    onClick: () -> Unit
) {
    val colors = OETheme.colors
    Box(
        modifier = Modifier
            .clip(CircleShape)
            .background(if (selected) colors.buttonPrimaryBg else colors.surface)
            .border(0.8.dp, if (selected) colors.buttonPrimaryBg else colors.border, CircleShape)
            .clickable { onClick() }
            .padding(horizontal = 13.dp, vertical = 7.dp)
    ) {
        Text(
            text = label,
            color = if (selected) colors.buttonPrimaryFg else colors.textSecondary,
            fontSize = 12.sp,
            fontWeight = FontWeight.SemiBold
        )
    }
}
