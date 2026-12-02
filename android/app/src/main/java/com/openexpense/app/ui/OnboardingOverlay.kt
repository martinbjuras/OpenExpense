package com.openexpense.app.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.ArrowDownward
import androidx.compose.material.icons.rounded.AttachMoney
import androidx.compose.material.icons.rounded.CalendarMonth
import androidx.compose.material.icons.rounded.Contactless
import androidx.compose.material.icons.rounded.GridView
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.openexpense.app.service.CurrencyFormatter
import com.openexpense.app.ui.components.CategoryBadgeIcon
import com.openexpense.app.ui.components.MinimalCard
import com.openexpense.app.ui.spending.FilterChipPill
import com.openexpense.app.ui.theme.OETheme
import kotlin.math.PI
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin

private data class TutorialStep(
    val tab: AppTab,
    val icon: ImageVector,
    val accent: Color,
    val title: String,
    val detail: String
)

@Composable
fun OnboardingOverlay(
    selectedCurrency: String,
    onSelectCurrency: (String) -> Unit,
    onSwitchTab: (AppTab) -> Unit,
    onFinish: () -> Unit
) {
    val colors = OETheme.colors
    var stepIndex by remember { mutableIntStateOf(0) }

    val steps = remember(colors) {
        listOf(
            TutorialStep(
                tab = AppTab.OVERVIEW,
                icon = Icons.Rounded.AttachMoney,
                accent = colors.accentPositive,
                title = "Choose Your Main Currency",
                detail = "Pick the currency you budget in. Foreign purchases automatically convert to your home currency."
            ),
            TutorialStep(
                tab = AppTab.OVERVIEW,
                icon = Icons.Rounded.CalendarMonth,
                accent = Color(0xFF3B82F6),
                title = "Tap the Date for More Ranges",
                detail = "Step month by month with the arrows, or tap the month name to view 3 Months, 6 Months, 1 Year, or All Time."
            ),
            TutorialStep(
                tab = AppTab.OVERVIEW,
                icon = Icons.Rounded.GridView,
                accent = colors.accentPositive,
                title = "Overview at a Glance",
                detail = "Net Balance, Income vs. Spending, Spend by Card, and Categories all live here. Tap any card or category to filter Spending."
            ),
            TutorialStep(
                tab = AppTab.SPENDING,
                icon = Icons.Rounded.Add,
                accent = Color(0xFFF59E0B),
                title = "Log in 2 Seconds",
                detail = "Tap + to log an expense with the one-thumb numpad, multi-currency travel picker, and monthly recurring toggle."
            ),
            TutorialStep(
                tab = AppTab.INCOME,
                icon = Icons.Rounded.ArrowDownward,
                accent = colors.accentPositive,
                title = "Separate Income Ledger",
                detail = "Track paychecks, freelance work, or transfers here—optionally linked to a card—without cluttering your daily spending."
            ),
            TutorialStep(
                tab = AppTab.SETTINGS,
                icon = Icons.Rounded.Contactless,
                accent = Color(0xFF8B5CF6),
                title = "Automate Google Wallet & More",
                detail = "Enable on-device Google Wallet & bank notification auto-logging, custom cards, recurring bills, and Light/Dark themes right here."
            )
        )
    }

    val current = steps[stepIndex.coerceIn(0, steps.lastIndex)]

    LaunchedEffect(stepIndex) {
        onSwitchTab(current.tab)
    }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(Color.Black.copy(alpha = 0.62f))
            .clickable(
                indication = null,
                interactionSource = remember { MutableInteractionSource() }
            ) {
                if (stepIndex < steps.lastIndex) stepIndex++ else {
                    onSwitchTab(AppTab.OVERVIEW)
                    onFinish()
                }
            }
    ) {
        // Minimal curved pointer arrow (hidden on Step 1 currency setup)
        if (stepIndex > 0) {
            Canvas(modifier = Modifier.fillMaxSize()) {
                val w = size.width
                val h = size.height
                val (from, control, to) = when (stepIndex) {
                    1 -> Triple(Offset(w * 0.64f, h * 0.34f), Offset(w * 0.76f, h * 0.20f), Offset(w * 0.80f, h * 0.11f))
                    2 -> Triple(Offset(w * 0.45f, h * 0.48f), Offset(w * 0.36f, h * 0.36f), Offset(w * 0.50f, h * 0.28f))
                    3 -> Triple(Offset(w * 0.72f, h * 0.66f), Offset(w * 0.86f, h * 0.78f), Offset(w * 0.86f, h * 0.86f))
                    4 -> Triple(Offset(w * 0.54f, h * 0.48f), Offset(w * 0.62f, h * 0.36f), Offset(w * 0.48f, h * 0.27f))
                    else -> Triple(Offset(w * 0.48f, h * 0.44f), Offset(w * 0.38f, h * 0.30f), Offset(w * 0.50f, h * 0.20f))
                }

                val shaft = Path().apply {
                    moveTo(from.x, from.y)
                    quadraticTo(control.x, control.y, to.x, to.y)
                }
                drawPath(
                    path = shaft,
                    color = Color.White,
                    style = Stroke(width = 6f, cap = StrokeCap.Round, join = StrokeJoin.Round)
                )

                val angle = atan2((to.y - control.y).toDouble(), (to.x - control.x).toDouble())
                val headLen = 28.0
                val spread = PI / 5.5
                val left = Offset(
                    (to.x - headLen * cos(angle - spread)).toFloat(),
                    (to.y - headLen * sin(angle - spread)).toFloat()
                )
                val right = Offset(
                    (to.x - headLen * cos(angle + spread)).toFloat(),
                    (to.y - headLen * sin(angle + spread)).toFloat()
                )
                val head = Path().apply {
                    moveTo(left.x, left.y)
                    lineTo(to.x, to.y)
                    lineTo(right.x, right.y)
                }
                drawPath(
                    path = head,
                    color = Color.White,
                    style = Stroke(width = 6f, cap = StrokeCap.Round, join = StrokeJoin.Round)
                )
            }
        }

        // Tooltip Card
        Box(
            modifier = Modifier
                .align(Alignment.Center)
                .padding(horizontal = 20.dp)
                .clickable(
                    indication = null,
                    interactionSource = remember { MutableInteractionSource() }
                ) {}
        ) {
            MinimalCard(padding = 18.dp, cornerRadius = 22.dp) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    CategoryBadgeIcon(icon = current.icon, color = current.accent, size = 36.dp)
                    Spacer(modifier = Modifier.width(12.dp))
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            text = "STEP ${stepIndex + 1} OF ${steps.size} • ${current.tab.title.uppercase()}",
                            color = colors.textTertiary,
                            fontSize = 10.sp,
                            fontWeight = FontWeight.Bold,
                            letterSpacing = 1.sp
                        )
                        Text(
                            text = current.title,
                            color = colors.textPrimary,
                            fontSize = 16.sp,
                            fontWeight = FontWeight.Bold
                        )
                    }
                    Text(
                        text = "Skip",
                        color = colors.textSecondary,
                        fontSize = 13.sp,
                        fontWeight = FontWeight.SemiBold,
                        modifier = Modifier.clickable {
                            onSwitchTab(AppTab.OVERVIEW)
                            onFinish()
                        }
                    )
                }

                Spacer(modifier = Modifier.height(12.dp))
                Text(
                    text = current.detail,
                    color = colors.textSecondary,
                    fontSize = 13.5.sp,
                    lineHeight = 19.sp
                )

                if (stepIndex == 0) {
                    Spacer(modifier = Modifier.height(12.dp))
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .horizontalScroll(rememberScrollState()),
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        CurrencyFormatter.commonCurrencies.forEach { (code, label) ->
                            FilterChipPill(
                                label = label,
                                selected = selectedCurrency.equals(code, ignoreCase = true),
                                onClick = { onSelectCurrency(code) }
                            )
                        }
                    }
                }

                Spacer(modifier = Modifier.height(16.dp))
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        steps.indices.forEach { i ->
                            Box(
                                modifier = Modifier
                                    .width(if (i == stepIndex) 18.dp else 6.dp)
                                    .height(6.dp)
                                    .clip(CircleShape)
                                    .background(if (i == stepIndex) colors.textPrimary else colors.border)
                            )
                        }
                    }

                    Row(
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        if (stepIndex > 0) {
                            Text(
                                text = "Back",
                                color = colors.textSecondary,
                                fontSize = 13.sp,
                                fontWeight = FontWeight.SemiBold,
                                modifier = Modifier
                                    .clickable { stepIndex-- }
                                    .padding(horizontal = 8.dp, vertical = 6.dp)
                            )
                        }
                        Box(
                            modifier = Modifier
                                .clip(CircleShape)
                                .background(colors.buttonPrimaryBg)
                                .clickable {
                                    if (stepIndex < steps.lastIndex) {
                                        stepIndex++
                                    } else {
                                        onSwitchTab(AppTab.OVERVIEW)
                                        onFinish()
                                    }
                                }
                                .padding(horizontal = 18.dp, vertical = 9.dp)
                        ) {
                            Text(
                                text = if (stepIndex == steps.lastIndex) "Done" else "Next",
                                color = colors.buttonPrimaryFg,
                                fontSize = 14.sp,
                                fontWeight = FontWeight.SemiBold
                            )
                        }
                    }
                }
            }
        }
    }
}
