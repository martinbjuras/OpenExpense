package com.openexpense.app.ui.income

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
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.AccountBalanceWallet
import androidx.compose.material.icons.rounded.ArrowDownward
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.openexpense.app.data.entities.IncomeEntryEntity
import com.openexpense.app.service.CurrencyFormatter
import com.openexpense.app.ui.components.CategoryBadgeIcon
import com.openexpense.app.ui.components.DateRangeSwitcher
import com.openexpense.app.ui.components.MinimalCard
import com.openexpense.app.ui.components.MinimalEmptyState
import com.openexpense.app.ui.theme.OETheme
import com.openexpense.app.ui.theme.parseHexColor
import com.openexpense.app.viewmodel.AppUiState
import com.openexpense.app.viewmodel.DateRangeFilter
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

@Composable
fun IncomeScreen(
    uiState: AppUiState,
    dateRange: DateRangeFilter,
    onDateRangeChange: (DateRangeFilter) -> Unit,
    onIncomeClick: (IncomeEntryEntity) -> Unit
) {
    val colors = OETheme.colors
    val currency = uiState.prefs.currencyCode
    val cardsById = remember(uiState.cards) { uiState.cards.associateBy { it.id } }

    var selectedCardId by remember { mutableStateOf<String?>(null) }

    val monthIncome = remember(uiState.income, dateRange) {
        uiState.income.filter { dateRange.contains(it.dateMillis) }
    }
    val filteredIncome = remember(monthIncome, selectedCardId) {
        if (selectedCardId == null) monthIncome else monthIncome.filter { it.cardId == selectedCardId }
    }
    val filteredTotal = remember(filteredIncome) { filteredIncome.sumOf { it.amount } }

    val ytdTotal = remember(uiState.income, dateRange.anchorYear) {
        val cal = Calendar.getInstance()
        uiState.income.filter { entry ->
            cal.timeInMillis = entry.dateMillis
            cal.get(Calendar.YEAR) == dateRange.anchorYear
        }.sumOf { it.amount }
    }

    val cardsWithIncome = remember(uiState.cards, uiState.income) {
        val ids = uiState.income.mapNotNull { it.cardId }.toSet()
        uiState.cards.filter { it.id in ids }
    }

    val shortDateFmt = remember { SimpleDateFormat("MMM d", Locale.getDefault()) }

    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .background(colors.background),
        contentPadding = PaddingValues(start = 20.dp, end = 20.dp, top = 16.dp, bottom = 120.dp),
        verticalArrangement = Arrangement.spacedBy(20.dp)
    ) {
        item {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = "Income",
                    color = colors.textPrimary,
                    fontSize = 28.sp,
                    fontWeight = FontWeight.Bold
                )
                DateRangeSwitcher(range = dateRange, onRangeChange = onDateRangeChange)
            }
        }

        // Hero Card (matches iOS IncomeView)
        item {
            MinimalCard(padding = 20.dp, cornerRadius = 24.dp) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = if (selectedCardId == null) "RECEIVED • ${dateRange.title().uppercase()}" else "CARD INCOME",
                        color = colors.textSecondary,
                        fontSize = 11.sp,
                        fontWeight = FontWeight.SemiBold,
                        letterSpacing = 1.2.sp
                    )
                    Text(
                        text = "${filteredIncome.size} ${if (filteredIncome.size == 1) "payment" else "payments"}",
                        color = colors.textTertiary,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Medium
                    )
                }

                Spacer(modifier = Modifier.height(10.dp))

                Text(
                    text = CurrencyFormatter.format(filteredTotal, currency),
                    color = colors.accentPositive,
                    fontSize = 40.sp,
                    fontWeight = FontWeight.Bold,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )

                Spacer(modifier = Modifier.height(8.dp))

                Text(
                    text = "Year to date: ${CurrencyFormatter.format(ytdTotal, currency)}",
                    color = colors.textSecondary,
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Medium
                )
            }
        }

        // Card filter pills (shown when cards have income entries, matching iOS)
        if (cardsWithIncome.isNotEmpty()) {
            item {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .horizontalScroll(rememberScrollState()),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    IncomeCardPill(
                        title = "All",
                        dotColor = colors.textPrimary,
                        selected = selectedCardId == null,
                        onClick = { selectedCardId = null }
                    )
                    cardsWithIncome.forEach { card ->
                        val selected = selectedCardId == card.id
                        IncomeCardPill(
                            title = card.name,
                            dotColor = parseHexColor(card.colorHex),
                            selected = selected,
                            onClick = { selectedCardId = if (selected) null else card.id }
                        )
                    }
                }
            }
        }

        if (filteredIncome.isEmpty()) {
            item {
                MinimalEmptyState(
                    icon = Icons.Rounded.AccountBalanceWallet,
                    title = "No payments logged",
                    subtitle = "Log paychecks, freelance work, or transfers — optionally linked to a card or bank account."
                )
            }
        } else {
            item {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text(
                        text = "PAYMENTS",
                        color = colors.textSecondary,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.SemiBold,
                        letterSpacing = 0.6.sp,
                        modifier = Modifier.padding(horizontal = 4.dp)
                    )

                    MinimalCard(padding = 0.dp, cornerRadius = 20.dp) {
                        filteredIncome.forEachIndexed { idx, entry ->
                            val linkedCard = entry.cardId?.let { cardsById[it] }
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clickable { onIncomeClick(entry) }
                                    .padding(horizontal = 14.dp, vertical = 12.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                CategoryBadgeIcon(
                                    icon = Icons.Rounded.ArrowDownward,
                                    color = colors.accentPositive,
                                    size = 40.dp
                                )
                                Spacer(modifier = Modifier.width(14.dp))
                                Column(
                                    modifier = Modifier.weight(1f),
                                    verticalArrangement = Arrangement.spacedBy(2.dp)
                                ) {
                                    Text(
                                        text = entry.source,
                                        color = colors.textPrimary,
                                        fontSize = 15.sp,
                                        fontWeight = FontWeight.SemiBold,
                                        maxLines = 1,
                                        overflow = TextOverflow.Ellipsis
                                    )
                                    Row(
                                        verticalAlignment = Alignment.CenterVertically,
                                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                                    ) {
                                        if (linkedCard != null) {
                                            Row(
                                                verticalAlignment = Alignment.CenterVertically,
                                                horizontalArrangement = Arrangement.spacedBy(4.dp)
                                            ) {
                                                Box(
                                                    modifier = Modifier
                                                        .size(6.dp)
                                                        .clip(CircleShape)
                                                        .background(parseHexColor(linkedCard.colorHex))
                                                )
                                                Text(
                                                    text = linkedCard.name,
                                                    color = colors.textSecondary,
                                                    fontSize = 12.sp,
                                                    fontWeight = FontWeight.Medium
                                                )
                                            }
                                        } else {
                                            Text(
                                                text = entry.displayAccountName(null),
                                                color = colors.textSecondary,
                                                fontSize = 12.sp,
                                                fontWeight = FontWeight.Medium
                                            )
                                        }
                                        Text(
                                            text = "• ${shortDateFmt.format(Date(entry.dateMillis))}",
                                            color = colors.textTertiary,
                                            fontSize = 12.sp
                                        )
                                    }
                                }
                                Column(horizontalAlignment = Alignment.End) {
                                    Text(
                                        text = CurrencyFormatter.format(entry.amount, currency, showSign = true),
                                        color = colors.accentPositive,
                                        fontSize = 15.sp,
                                        fontWeight = FontWeight.SemiBold
                                    )
                                    if (entry.originalAmount != null && !entry.originalCurrency.isNullOrBlank()) {
                                        Text(
                                            text = CurrencyFormatter.format(entry.originalAmount, entry.originalCurrency),
                                            color = colors.textTertiary,
                                            fontSize = 11.sp,
                                            fontWeight = FontWeight.Medium
                                        )
                                    }
                                }
                            }

                            if (idx < filteredIncome.lastIndex) {
                                HorizontalDivider(
                                    color = colors.borderSubtle,
                                    thickness = 0.8.dp,
                                    modifier = Modifier.padding(start = 68.dp)
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun IncomeCardPill(
    title: String,
    dotColor: Color,
    selected: Boolean,
    onClick: () -> Unit
) {
    val colors = OETheme.colors
    Row(
        modifier = Modifier
            .clip(CircleShape)
            .background(if (selected) colors.buttonPrimaryBg else colors.surface)
            .border(0.75.dp, if (selected) Color.Transparent else colors.border, CircleShape)
            .clickable { onClick() }
            .padding(horizontal = 13.dp, vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(6.dp)
    ) {
        Box(
            modifier = Modifier
                .size(7.dp)
                .clip(CircleShape)
                .background(if (selected) colors.buttonPrimaryFg else dotColor)
        )
        Text(
            text = title,
            color = if (selected) colors.buttonPrimaryFg else colors.textPrimary,
            fontSize = 13.sp,
            fontWeight = FontWeight.SemiBold
        )
    }
}
