package com.openexpense.app.ui.spending

import androidx.compose.animation.core.animateFloatAsState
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
import androidx.compose.material.icons.rounded.Contactless
import androidx.compose.material.icons.rounded.CreditCard
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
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
import com.openexpense.app.ui.theme.CategoryIcons
import com.openexpense.app.ui.theme.OETheme
import com.openexpense.app.ui.theme.parseHexColor
import com.openexpense.app.viewmodel.AppUiState
import com.openexpense.app.viewmodel.CardFilter
import com.openexpense.app.viewmodel.DateRangeFilter
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import kotlin.math.abs
import kotlin.math.roundToInt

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
    val prefs = uiState.prefs
    val currency = prefs.currencyCode

    val categoriesById = remember(uiState.categories) { uiState.categories.associateBy { it.id } }
    val cardsById = remember(uiState.cards) { uiState.cards.associateBy { it.id } }

    val monthExpenses = remember(uiState.expenses, dateRange) {
        uiState.expenses.filter { dateRange.contains(it.dateMillis) }
    }

    val budgetSpent = remember(monthExpenses, prefs.excludeRecurringFromMonthly) {
        if (prefs.excludeRecurringFromMonthly) {
            monthExpenses.filter { !it.isRecurring }.sumOf { it.amount }
        } else {
            monthExpenses.sumOf { it.amount }
        }
    }

    val hasUnassignedExpenses = remember(monthExpenses) {
        monthExpenses.any { it.cardId == null }
    }

    val filteredExpenses = remember(monthExpenses, selectedCategoryId, cardFilter) {
        monthExpenses.filter { exp ->
            val matchesCategory = selectedCategoryId == null || exp.categoryId == selectedCategoryId
            val matchesCard = when (cardFilter) {
                CardFilter.All -> true
                CardFilter.Unassigned -> exp.cardId == null
                is CardFilter.Specific -> exp.cardId == cardFilter.cardId
            }
            matchesCategory && matchesCard
        }
    }

    val filteredTotal = remember(filteredExpenses) { filteredExpenses.sumOf { it.amount } }

    val categoryTotals = remember(monthExpenses, uiState.categories) {
        val grouped = monthExpenses.groupBy { it.categoryId }
        uiState.categories.mapNotNull { cat ->
            val items = grouped[cat.id]
            if (items.isNullOrEmpty()) null else cat to items.sumOf { it.amount }
        }.sortedByDescending { it.second }
    }

    val groupedByDay = remember(filteredExpenses) {
        filteredExpenses
            .groupBy { startOfDayMillis(it.dateMillis) }
            .entries
            .sortedByDescending { it.key }
            .map { (dayStart, items) -> dayStart to items.sortedByDescending { it.dateMillis } }
    }

    val isUnfiltered = selectedCategoryId == null && cardFilter == CardFilter.All

    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .background(colors.background),
        contentPadding = PaddingValues(start = 20.dp, end = 20.dp, top = 16.dp, bottom = 120.dp),
        verticalArrangement = Arrangement.spacedBy(20.dp)
    ) {
        // Header (matches iOS SpendingView)
        item {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = "Spending",
                    color = colors.textPrimary,
                    fontSize = 28.sp,
                    fontWeight = FontWeight.Bold
                )
                DateRangeSwitcher(range = dateRange, onRangeChange = onDateRangeChange)
            }
        }

        // Hero Card (matches iOS SpendingView heroCard + budgetProgressBar)
        item {
            MinimalCard(padding = 20.dp, cornerRadius = 24.dp) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = if (isUnfiltered) "TOTAL SPENT" else "FILTERED SPEND",
                        color = colors.textSecondary,
                        fontSize = 11.sp,
                        fontWeight = FontWeight.SemiBold,
                        letterSpacing = 1.2.sp
                    )
                    Text(
                        text = "${filteredExpenses.size} ${if (filteredExpenses.size == 1) "item" else "items"}",
                        color = colors.textTertiary,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Medium
                    )
                }

                Spacer(modifier = Modifier.height(10.dp))

                Text(
                    text = CurrencyFormatter.format(filteredTotal, currency),
                    color = colors.textPrimary,
                    fontSize = 40.sp,
                    fontWeight = FontWeight.Bold,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )

                if (prefs.monthlyBudgetEnabled && prefs.monthlyBudgetAmount > 0 && dateRange.isSingleMonth && isUnfiltered) {
                    val ratio = (budgetSpent / prefs.monthlyBudgetAmount).coerceIn(0.0, 1.0).toFloat()
                    val animatedRatio by animateFloatAsState(targetValue = ratio, label = "spendingBudgetRatio")
                    val remaining = prefs.monthlyBudgetAmount - budgetSpent
                    val barColor = when {
                        budgetSpent > prefs.monthlyBudgetAmount -> colors.accentDanger
                        ratio > 0.8f -> colors.accentWarning
                        else -> colors.textPrimary
                    }
                    val exclSuffix = if (prefs.excludeRecurringFromMonthly) " • excl. recurring" else ""

                    Spacer(modifier = Modifier.height(14.dp))

                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(6.dp)
                            .clip(CircleShape)
                            .background(colors.surfaceElevated)
                    ) {
                        Box(
                            modifier = Modifier
                                .fillMaxWidth(animatedRatio.coerceAtLeast(0.02f))
                                .height(6.dp)
                                .clip(CircleShape)
                                .background(barColor)
                        )
                    }

                    Spacer(modifier = Modifier.height(8.dp))

                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Text(
                            text = if (remaining >= 0) {
                                "${CurrencyFormatter.format(remaining, currency)} left of ${CurrencyFormatter.format(prefs.monthlyBudgetAmount, currency)}$exclSuffix"
                            } else {
                                "Over budget by ${CurrencyFormatter.format(abs(remaining), currency)}$exclSuffix"
                            },
                            color = if (remaining >= 0) colors.textSecondary else colors.accentDanger,
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Medium,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                            modifier = Modifier.weight(1f)
                        )
                        Spacer(modifier = Modifier.width(8.dp))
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

        // Card filter row (only when cards exist or Unassigned filter is active)
        if (uiState.cards.isNotEmpty() || cardFilter == CardFilter.Unassigned) {
            item {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .horizontalScroll(rememberScrollState()),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    RichFilterChip(
                        title = "All Cards",
                        icon = Icons.Rounded.CreditCard,
                        dotColor = null,
                        tintColor = colors.textPrimary,
                        subtitle = null,
                        selected = cardFilter == CardFilter.All,
                        onClick = { onCardFilterChange(CardFilter.All) }
                    )

                    uiState.cards.forEach { card ->
                        val selected = cardFilter is CardFilter.Specific && cardFilter.cardId == card.id
                        val cardSum = monthExpenses.filter { it.cardId == card.id }.sumOf { it.amount }
                        RichFilterChip(
                            title = card.name,
                            icon = null,
                            dotColor = parseHexColor(card.colorHex),
                            tintColor = parseHexColor(card.colorHex),
                            subtitle = if (cardSum > 0) CurrencyFormatter.format(cardSum, currency) else null,
                            selected = selected,
                            onClick = {
                                onCardFilterChange(if (selected) CardFilter.All else CardFilter.Specific(card.id))
                            }
                        )
                    }

                    if (hasUnassignedExpenses || cardFilter == CardFilter.Unassigned) {
                        val selected = cardFilter == CardFilter.Unassigned
                        val unassignedSum = monthExpenses.filter { it.cardId == null }.sumOf { it.amount }
                        RichFilterChip(
                            title = "Unassigned",
                            icon = null,
                            dotColor = colors.textSecondary,
                            tintColor = colors.textSecondary,
                            subtitle = if (unassignedSum > 0) CurrencyFormatter.format(unassignedSum, currency) else null,
                            selected = selected,
                            onClick = {
                                onCardFilterChange(if (selected) CardFilter.All else CardFilter.Unassigned)
                            }
                        )
                    }
                }
            }
        }

        // Category filter row (only shown when categories have spending in this period, matching iOS)
        if (categoryTotals.isNotEmpty()) {
            item {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .horizontalScroll(rememberScrollState()),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    RichFilterChip(
                        title = "All",
                        icon = null,
                        dotColor = null,
                        tintColor = colors.textPrimary,
                        subtitle = null,
                        selected = selectedCategoryId == null,
                        onClick = { onCategoryFilterChange(null) }
                    )

                    categoryTotals.forEach { (cat, total) ->
                        val selected = selectedCategoryId == cat.id
                        RichFilterChip(
                            title = cat.name,
                            icon = CategoryIcons.resolve(cat.icon),
                            dotColor = null,
                            tintColor = parseHexColor(cat.colorHex),
                            subtitle = CurrencyFormatter.format(total, currency),
                            selected = selected,
                            onClick = {
                                onCategoryFilterChange(if (selected) null else cat.id)
                            }
                        )
                    }
                }
            }
        }

        // Transactions Section
        if (groupedByDay.isEmpty()) {
            item {
                MinimalEmptyState(
                    icon = Icons.Rounded.CreditCard,
                    title = "No transactions yet",
                    subtitle = "Tap + below to add one, or connect Google Wallet in Settings for automatic logging."
                )
            }
        } else {
            groupedByDay.forEach { (dayStartMillis, items) ->
                item(key = dayStartMillis) {
                    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(horizontal = 4.dp),
                            horizontalArrangement = Arrangement.SpaceBetween
                        ) {
                            Text(
                                text = dayHeading(dayStartMillis),
                                color = colors.textSecondary,
                                fontSize = 12.sp,
                                fontWeight = FontWeight.SemiBold,
                                letterSpacing = 0.6.sp
                            )
                            Text(
                                text = CurrencyFormatter.format(items.sumOf { it.amount }, currency),
                                color = colors.textTertiary,
                                fontSize = 12.sp,
                                fontWeight = FontWeight.Medium
                            )
                        }

                        MinimalCard(padding = 0.dp, cornerRadius = 20.dp) {
                            items.forEachIndexed { idx, exp ->
                                val cat = exp.categoryId?.let { categoriesById[it] }
                                val linkedCard = exp.cardId?.let { cardsById[it] }
                                val cardLabel = linkedCard?.name ?: exp.cardName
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
                                        size = 40.dp
                                    )
                                    Spacer(modifier = Modifier.width(14.dp))
                                    Column(
                                        modifier = Modifier.weight(1f),
                                        verticalArrangement = Arrangement.spacedBy(2.dp)
                                    ) {
                                        Row(
                                            verticalAlignment = Alignment.CenterVertically,
                                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                                        ) {
                                            Text(
                                                text = exp.merchant,
                                                color = colors.textPrimary,
                                                fontSize = 15.sp,
                                                fontWeight = FontWeight.SemiBold,
                                                maxLines = 1,
                                                overflow = TextOverflow.Ellipsis
                                            )
                                            if (exp.isAutoLogged) {
                                                Box(
                                                    modifier = Modifier
                                                        .clip(CircleShape)
                                                        .background(colors.surfaceElevated)
                                                        .padding(horizontal = 5.dp, vertical = 2.dp)
                                                ) {
                                                    Icon(
                                                        imageVector = Icons.Rounded.Contactless,
                                                        contentDescription = "Auto-logged",
                                                        tint = colors.textSecondary,
                                                        modifier = Modifier.size(11.dp)
                                                    )
                                                }
                                            }
                                        }

                                        Row(
                                            verticalAlignment = Alignment.CenterVertically,
                                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                                        ) {
                                            Text(
                                                text = cat?.name ?: "Other",
                                                color = colors.textSecondary,
                                                fontSize = 12.sp,
                                                fontWeight = FontWeight.Medium
                                            )
                                            if (!cardLabel.isNullOrBlank()) {
                                                Row(
                                                    verticalAlignment = Alignment.CenterVertically,
                                                    horizontalArrangement = Arrangement.spacedBy(4.dp)
                                                ) {
                                                    if (linkedCard != null) {
                                                        Box(
                                                            modifier = Modifier
                                                                .size(6.dp)
                                                                .clip(CircleShape)
                                                                .background(parseHexColor(linkedCard.colorHex))
                                                        )
                                                    }
                                                    Text(
                                                        text = cardLabel,
                                                        color = colors.textTertiary,
                                                        fontSize = 12.sp,
                                                        fontWeight = FontWeight.Medium,
                                                        maxLines = 1,
                                                        overflow = TextOverflow.Ellipsis
                                                    )
                                                }
                                            } else if (exp.note.isNotBlank()) {
                                                Text(
                                                    text = "• ${exp.note}",
                                                    color = colors.textTertiary,
                                                    fontSize = 12.sp,
                                                    maxLines = 1,
                                                    overflow = TextOverflow.Ellipsis
                                                )
                                            }
                                        }
                                    }

                                    Spacer(modifier = Modifier.width(8.dp))

                                    Column(horizontalAlignment = Alignment.End) {
                                        Text(
                                            text = CurrencyFormatter.format(exp.amount, currency),
                                            color = colors.textPrimary,
                                            fontSize = 15.sp,
                                            fontWeight = FontWeight.SemiBold
                                        )
                                        if (exp.originalAmount != null && !exp.originalCurrency.isNullOrBlank()) {
                                            Text(
                                                text = CurrencyFormatter.format(exp.originalAmount, exp.originalCurrency),
                                                color = colors.textTertiary,
                                                fontSize = 11.sp,
                                                fontWeight = FontWeight.Medium
                                            )
                                        }
                                    }
                                }

                                if (idx < items.lastIndex) {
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
}

@Composable
private fun RichFilterChip(
    title: String,
    icon: ImageVector?,
    dotColor: Color?,
    tintColor: Color,
    subtitle: String?,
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
            .padding(horizontal = 13.dp, vertical = 9.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(6.dp)
    ) {
        if (icon != null) {
            Icon(
                imageVector = icon,
                contentDescription = null,
                tint = if (selected) colors.buttonPrimaryFg else tintColor,
                modifier = Modifier.size(13.dp)
            )
        } else if (dotColor != null) {
            Box(
                modifier = Modifier
                    .size(7.dp)
                    .clip(CircleShape)
                    .background(if (selected) colors.buttonPrimaryFg else dotColor)
            )
        }
        Text(
            text = title,
            color = if (selected) colors.buttonPrimaryFg else colors.textPrimary,
            fontSize = 13.sp,
            fontWeight = FontWeight.SemiBold
        )
        if (subtitle != null) {
            Text(
                text = subtitle,
                color = (if (selected) colors.buttonPrimaryFg else colors.textPrimary).copy(
                    alpha = if (selected) 0.7f else 0.55f
                ),
                fontSize = 12.sp,
                fontWeight = FontWeight.Medium
            )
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
            .padding(horizontal = 13.dp, vertical = 8.dp)
    ) {
        Text(
            text = label,
            color = if (selected) colors.buttonPrimaryFg else colors.textPrimary,
            fontSize = 13.sp,
            fontWeight = FontWeight.SemiBold
        )
    }
}

private fun startOfDayMillis(millis: Long): Long {
    val cal = Calendar.getInstance().apply {
        timeInMillis = millis
        set(Calendar.HOUR_OF_DAY, 0)
        set(Calendar.MINUTE, 0)
        set(Calendar.SECOND, 0)
        set(Calendar.MILLISECOND, 0)
    }
    return cal.timeInMillis
}

private fun dayHeading(dayStartMillis: Long): String {
    val today = startOfDayMillis(System.currentTimeMillis())
    val yesterday = Calendar.getInstance().apply {
        timeInMillis = today
        add(Calendar.DAY_OF_YEAR, -1)
    }.timeInMillis

    return when (dayStartMillis) {
        today -> "TODAY"
        yesterday -> "YESTERDAY"
        else -> SimpleDateFormat("EEE, MMM d", Locale.getDefault()).format(Date(dayStartMillis)).uppercase()
    }
}
