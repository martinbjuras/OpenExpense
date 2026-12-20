package com.openexpense.app.ui

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.ArrowDownward
import androidx.compose.material.icons.rounded.ArrowUpward
import androidx.compose.material.icons.rounded.GridView
import androidx.compose.material.icons.rounded.Tune
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.openexpense.app.data.entities.ExpenseEntity
import com.openexpense.app.data.entities.IncomeEntryEntity
import com.openexpense.app.ui.income.AddIncomeSheet
import com.openexpense.app.ui.income.IncomeScreen
import com.openexpense.app.ui.overview.OverviewScreen
import com.openexpense.app.ui.settings.SettingsScreen
import com.openexpense.app.ui.settings.SettingsSheetType
import com.openexpense.app.ui.settings.SettingsSubSheet
import com.openexpense.app.ui.spending.AddExpenseSheet
import com.openexpense.app.ui.spending.SpendingScreen
import com.openexpense.app.ui.theme.OETheme
import com.openexpense.app.viewmodel.CardFilter
import com.openexpense.app.viewmodel.OpenExpenseViewModel
import kotlinx.coroutines.launch
import kotlin.math.abs

enum class AppTab(val title: String, val icon: ImageVector) {
    OVERVIEW("Overview", Icons.Rounded.GridView),
    SPENDING("Spending", Icons.Rounded.ArrowUpward),
    INCOME("Income", Icons.Rounded.ArrowDownward),
    SETTINGS("Settings", Icons.Rounded.Tune)
}

@Composable
fun RootScreen(viewModel: OpenExpenseViewModel) {
    val colors = OETheme.colors
    val haptics = LocalHapticFeedback.current
    val scope = rememberCoroutineScope()

    val uiState by viewModel.uiState.collectAsState()
    val dateRange by viewModel.dateRange.collectAsState()
    val spendingCategoryFilter by viewModel.spendingCategoryFilter.collectAsState()
    val spendingCardFilter by viewModel.spendingCardFilter.collectAsState()

    val pagerState = rememberPagerState(initialPage = 0, pageCount = { AppTab.entries.size })
    val selectedTab = AppTab.entries[pagerState.currentPage]

    var showAddExpense by remember { mutableStateOf(false) }
    var editingExpense by remember { mutableStateOf<ExpenseEntity?>(null) }
    var showAddIncome by remember { mutableStateOf(false) }
    var editingIncome by remember { mutableStateOf<IncomeEntryEntity?>(null) }
    var activeSettingsSheet by remember { mutableStateOf<SettingsSheetType?>(null) }

    fun switchTab(target: AppTab) {
        val targetIndex = target.ordinal
        if (targetIndex == pagerState.currentPage) return
        haptics.performHapticFeedback(HapticFeedbackType.TextHandleMove)
        scope.launch {
            if (abs(targetIndex - pagerState.currentPage) == 1) {
                pagerState.animateScrollToPage(targetIndex)
            } else {
                // Jump directly on multi-tab skips to avoid flashing intermediate pages
                pagerState.scrollToPage(targetIndex)
            }
        }
    }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(colors.background)
            .statusBarsPadding()
    ) {
        HorizontalPager(
            state = pagerState,
            modifier = Modifier.fillMaxSize()
        ) { page ->
            when (AppTab.entries[page]) {
                AppTab.OVERVIEW -> OverviewScreen(
                    uiState = uiState,
                    dateRange = dateRange,
                    onDateRangeChange = viewModel::updateDateRange,
                    onToggleExcludeRecurring = viewModel::setExcludeRecurring,
                    onToggleCardsExpanded = viewModel::setOverviewCardsExpanded,
                    onAddCardClick = { activeSettingsSheet = SettingsSheetType.CARDS },
                    onSelectCardFilter = { filter ->
                        viewModel.setSpendingCardFilter(filter)
                        viewModel.setSpendingCategoryFilter(null)
                        switchTab(AppTab.SPENDING)
                    },
                    onSelectCategory = { catId ->
                        viewModel.setSpendingCategoryFilter(catId)
                        viewModel.setSpendingCardFilter(CardFilter.All)
                        switchTab(AppTab.SPENDING)
                    }
                )

                AppTab.SPENDING -> SpendingScreen(
                    uiState = uiState,
                    dateRange = dateRange,
                    selectedCategoryId = spendingCategoryFilter,
                    cardFilter = spendingCardFilter,
                    onDateRangeChange = viewModel::updateDateRange,
                    onCategoryFilterChange = viewModel::setSpendingCategoryFilter,
                    onCardFilterChange = viewModel::setSpendingCardFilter,
                    onExpenseClick = { editingExpense = it }
                )

                AppTab.INCOME -> IncomeScreen(
                    uiState = uiState,
                    dateRange = dateRange,
                    onDateRangeChange = viewModel::updateDateRange,
                    onIncomeClick = { editingIncome = it }
                )

                AppTab.SETTINGS -> SettingsScreen(
                    uiState = uiState,
                    viewModel = viewModel,
                    onOpenSheet = { activeSettingsSheet = it },
                    onReplayTutorial = {
                        switchTab(AppTab.OVERVIEW)
                        viewModel.setHasCompletedOnboarding(false)
                    }
                )
            }
        }

        // Floating Capsule Dock + Contextual "+" FAB
        Row(
            modifier = Modifier
                .align(Alignment.BottomCenter)
                .navigationBarsPadding()
                .padding(horizontal = 20.dp, vertical = 12.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Row(
                modifier = Modifier
                    .shadow(16.dp, CircleShape, ambientColor = Color.Black, spotColor = Color.Black)
                    .clip(CircleShape)
                    .background(colors.surface.copy(alpha = 0.96f))
                    .border(0.8.dp, colors.border, CircleShape)
                    .padding(5.dp),
                horizontalArrangement = Arrangement.spacedBy(4.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                AppTab.entries.forEach { tab ->
                    val isSelected = selectedTab == tab
                    Row(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(if (isSelected) colors.buttonPrimaryBg else Color.Transparent)
                            .clickable {
                                if (tab == AppTab.SPENDING) {
                                    viewModel.setSpendingCardFilter(CardFilter.All)
                                    viewModel.setSpendingCategoryFilter(null)
                                }
                                switchTab(tab)
                            }
                            .padding(horizontal = if (isSelected) 16.dp else 14.dp, vertical = 11.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Icon(
                            imageVector = tab.icon,
                            contentDescription = tab.title,
                            tint = if (isSelected) colors.buttonPrimaryFg else colors.textSecondary,
                            modifier = Modifier.size(18.dp)
                        )
                        if (isSelected) {
                            Spacer(modifier = Modifier.width(6.dp))
                            Text(
                                text = tab.title,
                                color = colors.buttonPrimaryFg,
                                fontSize = 13.sp,
                                fontWeight = FontWeight.SemiBold
                            )
                        }
                    }
                }
            }

            AnimatedVisibility(
                visible = selectedTab != AppTab.SETTINGS,
                enter = scaleIn() + fadeIn(),
                exit = scaleOut() + fadeOut()
            ) {
                Box(
                    modifier = Modifier
                        .size(52.dp)
                        .shadow(12.dp, CircleShape)
                        .clip(CircleShape)
                        .background(colors.buttonPrimaryBg)
                        .clickable {
                            haptics.performHapticFeedback(HapticFeedbackType.LongPress)
                            if (selectedTab == AppTab.INCOME) {
                                showAddIncome = true
                            } else {
                                showAddExpense = true
                            }
                        },
                    contentAlignment = Alignment.Center
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Add,
                        contentDescription = if (selectedTab == AppTab.INCOME) "Add Income" else "Add Expense",
                        tint = colors.buttonPrimaryFg,
                        modifier = Modifier.size(24.dp)
                    )
                }
            }
        }

        // First-launch interactive onboarding overlay
        if (!uiState.prefs.hasCompletedOnboarding) {
            OnboardingOverlay(
                selectedCurrency = uiState.prefs.currencyCode,
                onSelectCurrency = viewModel::setCurrencyCode,
                onSwitchTab = { switchTab(it) },
                onFinish = { viewModel.setHasCompletedOnboarding(true) }
            )
        }
    }

    // Add / Edit Expense Sheet
    if (showAddExpense || editingExpense != null) {
        AddExpenseSheet(
            uiState = uiState,
            editingExpense = editingExpense,
            onDismiss = {
                showAddExpense = false
                editingExpense = null
            },
            onSave = { amount, merchant, dateMillis, note, catId, cardId, isRec, foreignCur, rememberRule, existingId, customConverted ->
                viewModel.saveExpense(
                    amount, merchant, dateMillis, note, catId, cardId, isRec, foreignCur, rememberRule, existingId, customConverted
                )
            },
            onDelete = { viewModel.deleteExpense(it) }
        )
    }

    // Add / Edit Income Sheet
    if (showAddIncome || editingIncome != null) {
        AddIncomeSheet(
            uiState = uiState,
            editingIncome = editingIncome,
            onDismiss = {
                showAddIncome = false
                editingIncome = null
            },
            onSave = { amount, source, accLabel, dateMillis, note, cardId, foreignCur, existingId, customConverted ->
                viewModel.saveIncome(amount, source, accLabel, dateMillis, note, cardId, foreignCur, existingId, customConverted)
            },
            onDelete = { viewModel.deleteIncome(it) }
        )
    }

    // Settings management sheets
    activeSettingsSheet?.let { sheet ->
        SettingsSubSheet(
            sheetType = sheet,
            uiState = uiState,
            viewModel = viewModel,
            onDismiss = { activeSettingsSheet = null }
        )
    }
}
