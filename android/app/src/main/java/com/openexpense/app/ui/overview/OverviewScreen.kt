package com.openexpense.app.ui.overview

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.animateFloatAsState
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
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.ArrowDownward
import androidx.compose.material.icons.rounded.ArrowUpward
import androidx.compose.material.icons.rounded.Autorenew
import androidx.compose.material.icons.rounded.ChevronRight
import androidx.compose.material.icons.rounded.KeyboardArrowDown
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.openexpense.app.service.CurrencyFormatter
import com.openexpense.app.ui.components.CategoryBadge
import com.openexpense.app.ui.components.DateRangeSwitcher
import com.openexpense.app.ui.components.MinimalCard
import com.openexpense.app.ui.theme.OETheme
import com.openexpense.app.ui.theme.parseHexColor
import com.openexpense.app.viewmodel.AppUiState
import com.openexpense.app.viewmodel.CardFilter
import com.openexpense.app.viewmodel.DateRangeFilter
import kotlin.math.roundToInt

@Composable
fun OverviewScreen(
    uiState: AppUiState,
    dateRange: DateRangeFilter,
    onDateRangeChange: (DateRangeFilter) -> Unit,
    onToggleExcludeRecurring: (Boolean) -> Unit,
    onToggleCardsExpanded: (Boolean) -> Unit,
    onAddCardClick: () -> Unit,
    onSelectCardFilter: (CardFilter) -> Unit,
    onSelectCategory: (String) -> Unit
) {
    val colors = OETheme.colors
    val prefs = uiState.prefs
    val currency = prefs.currencyCode

    val monthExpenses = uiState.expenses.filter { dateRange.contains(it.dateMillis) }
    val monthIncome = uiState.income.filter { dateRange.contains(it.dateMillis) }

    val totalSpent = monthExpenses.sumOf { it.amount }
    val budgetSpent = if (prefs.excludeRecurringFromMonthly) {
        monthExpenses.filter { !it.isRecurring }.sumOf { it.amount }
    } else {
        totalSpent
    }
    val totalIncome = monthIncome.sumOf { it.amount }
    val netTotal = totalIncome - totalSpent
    val unassignedTotal = monthExpenses.filter { it.cardId == null }.sumOf { it.amount }

    val categoryBreakdown = uiState.categories.mapNotNull { cat ->
        val items = monthExpenses.filter { it.categoryId == cat.id }
        if (items.isEmpty()) null else Triple(cat, items.sumOf { it.amount }, items.size)
    }.sortedByDescending { it.second }

    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .background(colors.background),
        contentPadding = PaddingValues(start = 20.dp, end = 20.dp, top = 16.dp, bottom = 120.dp),
        verticalArrangement = Arrangement.spacedBy(22.dp)
    ) {
        // Header
        item {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = "Overview",
                    color = colors.textPrimary,
                    fontSize = 28.sp,
                    fontWeight = FontWeight.Bold
                )
                DateRangeSwitcher(range = dateRange, onRangeChange = onDateRangeChange)
            }
        }

        // Hero Net Balance Card
        item {
            val netColor = when {
                netTotal > 0 -> colors.accentPositive
                netTotal < 0 -> colors.accentDanger
                else -> colors.textPrimary
            }

            MinimalCard(padding = 20.dp, cornerRadius = 24.dp) {
                Text(
                    text = "NET BALANCE",
                    color = colors.textSecondary,
                    fontSize = 11.sp,
                    fontWeight = FontWeight.SemiBold,
                    letterSpacing = 1.2.sp
                )
                Spacer(modifier = Modifier.height(6.dp))
                Text(
                    text = CurrencyFormatter.format(netTotal, currency, showSign = netTotal != 0.0),
                    color = netColor,
                    fontSize = 36.sp,
                    fontWeight = FontWeight.Bold,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )

                Spacer(modifier = Modifier.height(16.dp))
                HorizontalDivider(color = colors.borderSubtle, thickness = 0.8.dp)
                Spacer(modifier = Modifier.height(16.dp))

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(14.dp)
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(
                                imageVector = Icons.Rounded.ArrowDownward,
                                contentDescription = null,
                                tint = colors.accentPositive,
                                modifier = Modifier.size(13.dp)
                            )
                            Spacer(modifier = Modifier.width(4.dp))
                            Text(
                                text = "INCOME",
                                color = colors.textSecondary,
                                fontSize = 10.sp,
                                fontWeight = FontWeight.SemiBold,
                                letterSpacing = 0.9.sp
                            )
                        }
                        Spacer(modifier = Modifier.height(4.dp))
                        Text(
                            text = CurrencyFormatter.format(totalIncome, currency),
                            color = colors.accentPositive,
                            fontSize = 20.sp,
                            fontWeight = FontWeight.Bold,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                        Text(
                            text = "${monthIncome.size} ${if (monthIncome.size == 1) "payment" else "payments"}",
                            color = colors.textTertiary,
                            fontSize = 11.sp
                        )
                    }

                    Box(
                        modifier = Modifier
                            .width(0.8.dp)
                            .height(44.dp)
                            .background(colors.borderSubtle)
                    )

                    Column(modifier = Modifier.weight(1f)) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(
                                imageVector = Icons.Rounded.ArrowUpward,
                                contentDescription = null,
                                tint = colors.accentDanger,
                                modifier = Modifier.size(13.dp)
                            )
                            Spacer(modifier = Modifier.width(4.dp))
                            Text(
                                text = "SPENDING",
                                color = colors.textSecondary,
                                fontSize = 10.sp,
                                fontWeight = FontWeight.SemiBold,
                                letterSpacing = 0.9.sp
                            )
                        }
                        Spacer(modifier = Modifier.height(4.dp))
                        Text(
                            text = CurrencyFormatter.format(totalSpent, currency),
                            color = colors.accentDanger,
                            fontSize = 20.sp,
                            fontWeight = FontWeight.Bold,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                        Text(
                            text = "${monthExpenses.size} ${if (monthExpenses.size == 1) "expense" else "expenses"}",
                            color = colors.textTertiary,
                            fontSize = 11.sp
                        )
                    }
                }

                if (prefs.monthlyBudgetEnabled && prefs.monthlyBudgetAmount > 0 && dateRange.isSingleMonth) {
                    val ratio = (budgetSpent / prefs.monthlyBudgetAmount).coerceIn(0.0, 1.0).toFloat()
                    val animatedRatio by animateFloatAsState(targetValue = ratio, label = "budgetRatio")
                    val barColor = when {
                        budgetSpent > prefs.monthlyBudgetAmount -> colors.accentDanger
                        ratio > 0.8f -> colors.accentWarning
                        else -> colors.textPrimary
                    }

                    Spacer(modifier = Modifier.height(16.dp))
                    HorizontalDivider(color = colors.borderSubtle, thickness = 0.8.dp)
                    Spacer(modifier = Modifier.height(12.dp))

                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(
                            text = "MONTHLY BUDGET",
                            color = colors.textSecondary,
                            fontSize = 10.sp,
                            fontWeight = FontWeight.SemiBold,
                            letterSpacing = 0.9.sp
                        )
                        Row(
                            modifier = Modifier
                                .clip(CircleShape)
                                .background(colors.surfaceElevated)
                                .clickable { onToggleExcludeRecurring(!prefs.excludeRecurringFromMonthly) }
                                .padding(horizontal = 8.dp, vertical = 3.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(4.dp)
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.Autorenew,
                                contentDescription = null,
                                tint = if (prefs.excludeRecurringFromMonthly) colors.accentWarning else colors.textTertiary,
                                modifier = Modifier.size(12.dp)
                            )
                            Text(
                                text = if (prefs.excludeRecurringFromMonthly) "Excl. recurring" else "Incl. recurring",
                                color = if (prefs.excludeRecurringFromMonthly) colors.accentWarning else colors.textTertiary,
                                fontSize = 11.sp,
                                fontWeight = FontWeight.SemiBold
                            )
                        }
                    }

                    Spacer(modifier = Modifier.height(8.dp))
                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(5.dp)
                            .clip(CircleShape)
                            .background(colors.surfaceElevated)
                    ) {
                        Box(
                            modifier = Modifier
                                .fillMaxWidth(animatedRatio.coerceAtLeast(0.02f))
                                .height(5.dp)
                                .clip(CircleShape)
                                .background(barColor)
                        )
                    }

                    Spacer(modifier = Modifier.height(6.dp))
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Text(
                            text = "${CurrencyFormatter.format(budgetSpent, currency)} of ${CurrencyFormatter.format(prefs.monthlyBudgetAmount, currency)}",
                            color = colors.textSecondary,
                            fontSize = 12.sp
                        )
                        Text(
                            text = "${((budgetSpent / prefs.monthlyBudgetAmount) * 100).roundToInt()}%",
                            color = barColor,
                            fontSize = 12.sp,
                            fontWeight = FontWeight.SemiBold
                        )
                    }
                }
            }
        }

        // Spend by Card Section
        item {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 2.dp),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    val chevronRotation by animateFloatAsState(
                        targetValue = if (prefs.overviewCardsExpanded) 0f else -90f,
                        label = "cardsChevron"
                    )
                    Row(
                        modifier = Modifier.clickable {
                            if (uiState.cards.isNotEmpty()) {
                                onToggleCardsExpanded(!prefs.overviewCardsExpanded)
                            }
                        },
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Text(
                            text = "SPEND BY CARD",
                            color = colors.textSecondary,
                            fontSize = 11.sp,
                            fontWeight = FontWeight.SemiBold,
                            letterSpacing = 1.1.sp
                        )
                        if (uiState.cards.isNotEmpty()) {
                            Text(
                                text = "(${uiState.cards.size})",
                                color = colors.textTertiary,
                                fontSize = 11.sp
                            )
                            Icon(
                                imageVector = Icons.Rounded.KeyboardArrowDown,
                                contentDescription = null,
                                tint = colors.textTertiary,
                                modifier = Modifier
                                    .size(16.dp)
                                    .rotate(chevronRotation)
                            )
                        }
                    }

                    Row(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(colors.surfaceElevated)
                            .clickable { onAddCardClick() }
                            .padding(horizontal = 10.dp, vertical = 4.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(3.dp)
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.Add,
                            contentDescription = null,
                            tint = colors.textSecondary,
                            modifier = Modifier.size(13.dp)
                        )
                        Text(
                            text = "Add",
                            color = colors.textSecondary,
                            fontSize = 12.sp,
                            fontWeight = FontWeight.SemiBold
                        )
                    }
                }

                if (uiState.cards.isEmpty()) {
                    MinimalCard(padding = 14.dp, cornerRadius = 18.dp) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Column(modifier = Modifier.weight(1f)) {
                                Text(
                                    text = "Classify spending by card",
                                    color = colors.textPrimary,
                                    fontSize = 14.sp,
                                    fontWeight = FontWeight.SemiBold
                                )
                                Text(
                                    text = "Track each card & auto-match Google Wallet.",
                                    color = colors.textSecondary,
                                    fontSize = 12.sp
                                )
                            }
                            Spacer(modifier = Modifier.width(10.dp))
                            Box(
                                modifier = Modifier
                                    .clip(CircleShape)
                                    .background(colors.buttonPrimaryBg)
                                    .clickable { onAddCardClick() }
                                    .padding(horizontal = 12.dp, vertical = 7.dp)
                            ) {
                                Text(
                                    text = "Add Card",
                                    color = colors.buttonPrimaryFg,
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.SemiBold
                                )
                            }
                        }
                    }
                } else {
                    AnimatedVisibility(visible = prefs.overviewCardsExpanded) {
                        MinimalCard(padding = 0.dp, cornerRadius = 18.dp) {
                            uiState.cards.forEachIndexed { index, card ->
                                val cardSpend = monthExpenses.filter { it.cardId == card.id }.sumOf { it.amount }
                                val cardIncome = monthIncome.filter { it.cardId == card.id }.sumOf { it.amount }

                                Row(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .clickable { onSelectCardFilter(CardFilter.Specific(card.id)) }
                                        .padding(horizontal = 14.dp, vertical = 12.dp),
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Box(
                                        modifier = Modifier
                                            .size(8.dp)
                                            .clip(CircleShape)
                                            .background(parseHexColor(card.colorHex))
                                    )
                                    Spacer(modifier = Modifier.width(10.dp))
                                    Column(modifier = Modifier.weight(1f)) {
                                        Text(
                                            text = card.name,
                                            color = colors.textPrimary,
                                            fontSize = 14.sp,
                                            fontWeight = FontWeight.SemiBold,
                                            maxLines = 1,
                                            overflow = TextOverflow.Ellipsis
                                        )
                                        if (card.subtitle.isNotBlank()) {
                                            Text(
                                                text = card.subtitle,
                                                color = colors.textTertiary,
                                                fontSize = 11.sp,
                                                maxLines = 1,
                                                overflow = TextOverflow.Ellipsis
                                            )
                                        }
                                    }
                                    if (cardIncome > 0) {
                                        Text(
                                            text = CurrencyFormatter.format(cardIncome, currency, showSign = true),
                                            color = colors.accentPositive,
                                            fontSize = 11.sp,
                                            fontWeight = FontWeight.SemiBold
                                        )
                                        Spacer(modifier = Modifier.width(8.dp))
                                    }
                                    Text(
                                        text = CurrencyFormatter.format(cardSpend, currency),
                                        color = if (cardSpend > 0) colors.textPrimary else colors.textTertiary,
                                        fontSize = 14.sp,
                                        fontWeight = FontWeight.Bold
                                    )
                                    Spacer(modifier = Modifier.width(4.dp))
                                    Icon(
                                        imageVector = Icons.Rounded.ChevronRight,
                                        contentDescription = null,
                                        tint = colors.textTertiary,
                                        modifier = Modifier.size(16.dp)
                                    )
                                }

                                if (index < uiState.cards.lastIndex || unassignedTotal > 0) {
                                    HorizontalDivider(
                                        color = colors.borderSubtle,
                                        thickness = 0.8.dp,
                                        modifier = Modifier.padding(start = 32.dp)
                                    )
                                }
                            }

                            if (unassignedTotal > 0) {
                                Row(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .clickable { onSelectCardFilter(CardFilter.Unassigned) }
                                        .padding(horizontal = 14.dp, vertical = 11.dp),
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Box(
                                        modifier = Modifier
                                            .size(8.dp)
                                            .clip(CircleShape)
                                            .background(colors.textTertiary)
                                    )
                                    Spacer(modifier = Modifier.width(10.dp))
                                    Text(
                                        text = "Unassigned",
                                        color = colors.textSecondary,
                                        fontSize = 13.sp,
                                        fontWeight = FontWeight.Medium,
                                        modifier = Modifier.weight(1f)
                                    )
                                    Text(
                                        text = CurrencyFormatter.format(unassignedTotal, currency),
                                        color = colors.textSecondary,
                                        fontSize = 13.sp,
                                        fontWeight = FontWeight.SemiBold
                                    )
                                    Spacer(modifier = Modifier.width(4.dp))
                                    Icon(
                                        imageVector = Icons.Rounded.ChevronRight,
                                        contentDescription = null,
                                        tint = colors.textTertiary,
                                        modifier = Modifier.size(16.dp)
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }

        // Spend by Category Section
        item {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(
                    text = "SPEND BY CATEGORY",
                    color = colors.textSecondary,
                    fontSize = 11.sp,
                    fontWeight = FontWeight.SemiBold,
                    letterSpacing = 1.1.sp,
                    modifier = Modifier.padding(horizontal = 2.dp)
                )

                if (categoryBreakdown.isEmpty()) {
                    MinimalCard(padding = 20.dp, cornerRadius = 20.dp) {
                        Text(
                            text = "No spending recorded for this period yet.",
                            color = colors.textSecondary,
                            fontSize = 14.sp,
                            modifier = Modifier.align(Alignment.CenterHorizontally)
                        )
                    }
                } else {
                    MinimalCard(padding = 0.dp, cornerRadius = 20.dp) {
                        categoryBreakdown.forEachIndexed { index, (cat, total, count) ->
                            val share = if (totalSpent > 0) (total / totalSpent).toFloat() else 0f
                            val catColor = parseHexColor(cat.colorHex)

                            Column(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clickable { onSelectCategory(cat.id) }
                                    .padding(horizontal = 16.dp, vertical = 13.dp),
                                verticalArrangement = Arrangement.spacedBy(9.dp)
                            ) {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    CategoryBadge(iconKey = cat.icon, color = catColor, size = 32.dp)
                                    Spacer(modifier = Modifier.width(12.dp))
                                    Column(modifier = Modifier.weight(1f)) {
                                        Text(
                                            text = cat.name,
                                            color = colors.textPrimary,
                                            fontSize = 14.sp,
                                            fontWeight = FontWeight.SemiBold
                                        )
                                        Text(
                                            text = "$count ${if (count == 1) "item" else "items"} • ${(share * 100).roundToInt()}%",
                                            color = colors.textTertiary,
                                            fontSize = 11.sp
                                        )
                                    }
                                    Text(
                                        text = CurrencyFormatter.format(total, currency),
                                        color = colors.textPrimary,
                                        fontSize = 14.sp,
                                        fontWeight = FontWeight.Bold
                                    )
                                    Spacer(modifier = Modifier.width(4.dp))
                                    Icon(
                                        imageVector = Icons.Rounded.ChevronRight,
                                        contentDescription = null,
                                        tint = colors.textTertiary,
                                        modifier = Modifier.size(16.dp)
                                    )
                                }

                                Box(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .height(4.dp)
                                        .clip(CircleShape)
                                        .background(colors.surfaceElevated)
                                ) {
                                    Box(
                                        modifier = Modifier
                                            .fillMaxWidth(share.coerceIn(0.03f, 1f))
                                            .height(4.dp)
                                            .clip(CircleShape)
                                            .background(catColor)
                                    )
                                }
                            }

                            if (index < categoryBreakdown.lastIndex) {
                                HorizontalDivider(
                                    color = colors.borderSubtle,
                                    thickness = 0.8.dp,
                                    modifier = Modifier.padding(start = 60.dp)
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}
