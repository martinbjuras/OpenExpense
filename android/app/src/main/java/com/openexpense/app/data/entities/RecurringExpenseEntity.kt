package com.openexpense.app.data.entities

import androidx.room.Entity
import androidx.room.ForeignKey
import androidx.room.Index
import androidx.room.PrimaryKey
import java.util.UUID

@Entity(
    tableName = "recurring_expenses",
    foreignKeys = [
        ForeignKey(
            entity = CategoryEntity::class,
            parentColumns = ["id"],
            childColumns = ["categoryId"],
            onDelete = ForeignKey.SET_NULL
        ),
        ForeignKey(
            entity = CardEntity::class,
            parentColumns = ["id"],
            childColumns = ["cardId"],
            onDelete = ForeignKey.SET_NULL
        )
    ],
    indices = [Index("categoryId"), Index("cardId")]
)
data class RecurringExpenseEntity(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val title: String,
    val amount: Double,
    val currencyCode: String? = null,
    val dayOfMonth: Int = 1,
    val note: String = "",
    val isActive: Boolean = true,
    val lastLoggedMonthKey: String = "",
    val categoryId: String? = null,
    val cardId: String? = null
) {
    fun isForeignCurrency(homeCode: String): Boolean {
        val code = currencyCode?.trim()
        return !code.isNullOrEmpty() && !code.equals(homeCode, ignoreCase = true)
    }
}
