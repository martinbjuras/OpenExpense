package com.openexpense.app

import android.app.Application
import com.openexpense.app.data.OpenExpenseDatabase
import com.openexpense.app.data.PreferencesManager
import com.openexpense.app.service.NotificationHelper

class OpenExpenseApp : Application() {
    lateinit var database: OpenExpenseDatabase
        private set
    lateinit var preferencesManager: PreferencesManager
        private set

    override fun onCreate() {
        super.onCreate()
        database = OpenExpenseDatabase.getInstance(this)
        preferencesManager = PreferencesManager(this)
        NotificationHelper.ensureChannel(this)
    }
}
