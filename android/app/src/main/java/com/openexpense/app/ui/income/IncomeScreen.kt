package com.openexpense.app.ui.income

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.ArrowDownward
import androidx.compose.material.icons.rounded.AccountBalanceWallet
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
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
import com.openexpense.app.viewmodel.AppUiState
import com.openexpense.app.viewmodel.DateRangeFilter
import java.text.SimpleDateFormat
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

    val filtered = remember(uiState.income, dateRange) {
        uiState.income.filter { dateRange.contains(it.dateMillis) }
    }
    val totalIncome = filtered.sumOf { it.amount }
    val dateFmt = remember { SimpleDateFormat("MMM d, yyyy", Locale.getDefault()) }

    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .background(colors.background),
        contentPadding = PaddingValues(start = 20.dp, end = 20.dp, top = 16.dp, bottom = 120.dp),
        verticalArrangement = Arrangement.spacedBy(18.dp)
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

        item {
            MinimalCard(padding = 20.dp, cornerRadius = 24.dp) {
                Text(
                    text = "TOTAL INCOME",
                    color = colors.textSecondary,
                    fontSize = 11.sp,
                    fontWeight = FontWeight.SemiBold,
                    letterSpacing = 1.2.sp
                )
                Spacer(modifier = Modifier.height(6.dp))
                Text(
                    text = CurrencyFormatter.format(totalIncome, currency, showSign = totalIncome > 0),
                    color = colors.accentPositive,
                    fontSize = 36.sp,
                    fontWeight = FontWeight.Bold
                )
                Spacer(modifier = Modifier.height(4.dp))
                Text(
                    text = "${filtered.size} ${if (filtered.size == 1) "entry" else "entries"} in ${dateRange.title()}",
                    color = colors.textTertiary,
                    fontSize = 12.sp
                )
            }
        }

        if (filtered.isEmpty()) {
            item {
                MinimalEmptyState(
                    icon = Icons.Rounded.AccountBalanceWallet,
                    title = "No income logged",
                    subtitle = "Tap + below to record paychecks, freelance work, or transfers."
                )
            }
        } else {
            item {
                MinimalCard(padding = 0.dp, cornerRadius = 20.dp) {
                    filtered.forEachIndexed { idx, entry ->
                        val accountName = entry.displayAccountName(entry.cardId?.let { cardsById[it]?.name })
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
                                size = 36.dp
                            )
                            Spacer(modifier = Modifier.width(12.dp))
                            Column(modifier = Modifier.weight(1f)) {
                                Text(
                                    text = entry.source,
                                    color = colors.textPrimary,
                                    fontSize = 14.sp,
                                    fontWeight = FontWeight.SemiBold,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis
                                )
                                Text(
                                    text = "$accountName • ${dateFmt.format(Date(entry.dateMillis))}",
                                    color = colors.textTertiary,
                                    fontSize = 11.sp,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis
                                )
                            }
                            Column(horizontalAlignment = Alignment.End) {
                                Text(
                                    text = CurrencyFormatter.format(entry.amount, currency, showSign = true),
                                    color = colors.accentPositive,
                                    fontSize = 14.sp,
                                    fontWeight = FontWeight.Bold
                                )
                                if (entry.originalAmount != null && !entry.originalCurrency.isNullOrBlank()) {
                                    Text(
                                        text = CurrencyFormatter.format(entry.originalAmount, entry.originalCurrency),
                                        color = colors.textTertiary,
                                        fontSize = 10.sp
                                    )
                                }
                            }
                        }

                        if (idx < filtered.lastIndex) {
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
