package com.openexpense.app.data

import android.content.Context
import androidx.room.Database
import androidx.room.Room
import androidx.room.RoomDatabase
import com.openexpense.app.data.dao.OpenExpenseDao
import com.openexpense.app.data.entities.BankParseRuleEntity
import com.openexpense.app.data.entities.CardEntity
import com.openexpense.app.data.entities.CategoryEntity
import com.openexpense.app.data.entities.ExpenseEntity
import com.openexpense.app.data.entities.IncomeEntryEntity
import com.openexpense.app.data.entities.MerchantRuleEntity
import com.openexpense.app.data.entities.RecurringExpenseEntity

@Database(
    entities = [
        ExpenseEntity::class,
        CategoryEntity::class,
        CardEntity::class,
        IncomeEntryEntity::class,
        MerchantRuleEntity::class,
        RecurringExpenseEntity::class,
        BankParseRuleEntity::class
    ],
    version = 1,
    exportSchema = false
)
abstract class OpenExpenseDatabase : RoomDatabase() {
    abstract fun dao(): OpenExpenseDao

    companion object {
        @Volatile
        private var INSTANCE: OpenExpenseDatabase? = null

        val defaultCategories: List<Triple<String, String, String>> = listOf(
            Triple("Food", "fork.knife", "F59E0B"),
            Triple("Coffee", "cup.and.saucer.fill", "D97706"),
            Triple("Groceries", "basket.fill", "10B981"),
            Triple("Transport", "car.fill", "3B82F6"),
            Triple("Shopping", "bag.fill", "EC4899"),
            Triple("Bills", "bolt.fill", "8B5CF6"),
            Triple("Entertainment", "play.fill", "EF4444"),
            Triple("Health", "heart.fill", "14B8A6"),
            Triple("Other", "ellipsis.circle.fill", "71717A")
        )

        fun getInstance(context: Context): OpenExpenseDatabase {
            return INSTANCE ?: synchronized(this) {
                INSTANCE ?: Room.databaseBuilder(
                    context.applicationContext,
                    OpenExpenseDatabase::class.java,
                    "openexpense.db"
                ).build().also { INSTANCE = it }
            }
        }

        suspend fun seedDefaultsIfNeeded(dao: OpenExpenseDao) {
            if (dao.countCategories() > 0) return
            val seeded = defaultCategories.mapIndexed { index, (name, icon, hex) ->
                CategoryEntity(
                    name = name,
                    icon = icon,
                    colorHex = hex,
                    sortOrder = index,
                    isDefault = true
                )
            }
            dao.upsertCategories(seeded)
        }
    }
}
