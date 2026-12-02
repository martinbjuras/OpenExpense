package com.openexpense.app.data.entities

import androidx.room.Entity
import androidx.room.ForeignKey
import androidx.room.Index
import androidx.room.PrimaryKey
import java.util.UUID

@Entity(
    tableName = "expenses",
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
    indices = [Index("categoryId"), Index("cardId"), Index("dateMillis")]
)
data class ExpenseEntity(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val amount: Double,
    val merchant: String,
    val dateMillis: Long = System.currentTimeMillis(),
    val note: String = "",
    val cardName: String? = null,
    val isAutoLogged: Boolean = false,
    val isRecurring: Boolean = false,
    val originalAmount: Double? = null,
    val originalCurrency: String? = null,
    val categoryId: String? = null,
    val cardId: String? = null
)
