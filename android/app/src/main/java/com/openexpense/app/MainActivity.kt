package com.openexpense.app

import android.graphics.Color
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.viewModels
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import com.openexpense.app.data.AppAppearance
import com.openexpense.app.ui.RootScreen
import com.openexpense.app.ui.theme.OpenExpenseTheme
import com.openexpense.app.viewmodel.OpenExpenseViewModel

class MainActivity : ComponentActivity() {

    private val viewModel: OpenExpenseViewModel by viewModels {
        val app = application as OpenExpenseApp
        OpenExpenseViewModel.Factory(app.database.dao(), app.preferencesManager)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()

        setContent {
            val uiState by viewModel.uiState.collectAsState()
            val appearance = uiState.prefs.appearance
            val isDark = when (appearance) {
                AppAppearance.DARK -> true
                AppAppearance.LIGHT -> false
                AppAppearance.SYSTEM -> isSystemInDarkTheme()
            }

            LaunchedEffect(isDark) {
                enableEdgeToEdge(
                    statusBarStyle = if (isDark) {
                        SystemBarStyle.dark(Color.TRANSPARENT)
                    } else {
                        SystemBarStyle.light(Color.TRANSPARENT, Color.TRANSPARENT)
                    },
                    navigationBarStyle = if (isDark) {
                        SystemBarStyle.dark(Color.TRANSPARENT)
                    } else {
                        SystemBarStyle.light(Color.TRANSPARENT, Color.TRANSPARENT)
                    }
                )
            }

            OpenExpenseTheme(appearance = appearance) {
                RootScreen(viewModel = viewModel)
            }
        }
    }

    override fun onResume() {
        super.onResume()
        viewModel.onAppResumed()
    }
}
