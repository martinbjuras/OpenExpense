package com.openexpense.app.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import com.openexpense.app.data.AppAppearance

@Immutable
data class OpenExpenseColors(
    val background: Color,
    val surface: Color,
    val surfaceElevated: Color,
    val border: Color,
    val borderSubtle: Color,
    val textPrimary: Color,
    val textSecondary: Color,
    val textTertiary: Color,
    val buttonPrimaryBg: Color,
    val buttonPrimaryFg: Color,
    val accentPositive: Color,
    val accentWarning: Color,
    val accentDanger: Color,
    val isDark: Boolean
)

val DarkOpenExpenseColors = OpenExpenseColors(
    background = Color(0xFF000000),
    surface = Color(0xFF0D0D0F),
    surfaceElevated = Color(0xFF16161A),
    border = Color(0xFF222227),
    borderSubtle = Color(0xFF18181C),
    textPrimary = Color(0xFFFFFFFF),
    textSecondary = Color(0xFF8E8E93),
    textTertiary = Color(0xFF52525B),
    buttonPrimaryBg = Color(0xFFFFFFFF),
    buttonPrimaryFg = Color(0xFF000000),
    accentPositive = Color(0xFF34D399),
    accentWarning = Color(0xFFFBBF24),
    accentDanger = Color(0xFFF87171),
    isDark = true
)

val LightOpenExpenseColors = OpenExpenseColors(
    background = Color(0xFFFFFFFF),
    surface = Color(0xFFF5F5F7),
    surfaceElevated = Color(0xFFEAEAEF),
    border = Color(0xFFE2E2E8),
    borderSubtle = Color(0xFFEBEBF0),
    textPrimary = Color(0xFF09090B),
    textSecondary = Color(0xFF63636A),
    textTertiary = Color(0xFF9A9AA3),
    buttonPrimaryBg = Color(0xFF09090B),
    buttonPrimaryFg = Color(0xFFFFFFFF),
    accentPositive = Color(0xFF059669),
    accentWarning = Color(0xFFD97706),
    accentDanger = Color(0xFFDC2626),
    isDark = false
)

val LocalOpenExpenseColors = staticCompositionLocalOf { DarkOpenExpenseColors }

object OETheme {
    val colors: OpenExpenseColors
        @Composable get() = LocalOpenExpenseColors.current
}

fun parseHexColor(hex: String, fallback: Color = Color(0xFF71717A)): Color {
    val cleaned = hex.trim().removePrefix("#")
    return runCatching {
        when (cleaned.length) {
            6 -> Color(("FF$cleaned").toLong(16))
            8 -> Color(cleaned.toLong(16))
            else -> fallback
        }
    }.getOrDefault(fallback)
}

@Composable
fun OpenExpenseTheme(
    appearance: AppAppearance,
    content: @Composable () -> Unit
) {
    val useDark = when (appearance) {
        AppAppearance.DARK -> true
        AppAppearance.LIGHT -> false
        AppAppearance.SYSTEM -> isSystemInDarkTheme()
    }

    val oeColors = if (useDark) DarkOpenExpenseColors else LightOpenExpenseColors
    val m3Scheme = if (useDark) {
        darkColorScheme(
            primary = oeColors.buttonPrimaryBg,
            onPrimary = oeColors.buttonPrimaryFg,
            background = oeColors.background,
            onBackground = oeColors.textPrimary,
            surface = oeColors.surface,
            onSurface = oeColors.textPrimary,
            surfaceVariant = oeColors.surfaceElevated,
            outline = oeColors.border
        )
    } else {
        lightColorScheme(
            primary = oeColors.buttonPrimaryBg,
            onPrimary = oeColors.buttonPrimaryFg,
            background = oeColors.background,
            onBackground = oeColors.textPrimary,
            surface = oeColors.surface,
            onSurface = oeColors.textPrimary,
            surfaceVariant = oeColors.surfaceElevated,
            outline = oeColors.border
        )
    }

    CompositionLocalProvider(LocalOpenExpenseColors provides oeColors) {
        MaterialTheme(
            colorScheme = m3Scheme,
            content = content
        )
    }
}
