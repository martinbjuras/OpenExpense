package com.openexpense.app.data.entities

import androidx.room.Entity
import androidx.room.ForeignKey
import androidx.room.Index
import androidx.room.PrimaryKey
import java.util.UUID

@Entity(
    tableName = "income_entries",
    foreignKeys = [
        ForeignKey(
            entity = CardEntity::class,
            parentColumns = ["id"],
            childColumns = ["cardId"],
            onDelete = ForeignKey.SET_NULL
        )
    ],
    indices = [Index("cardId"), Index("dateMillis")]
)
data class IncomeEntryEntity(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val amount: Double,
    val source: String,
    val accountLabel: String = "",
    val dateMillis: Long = System.currentTimeMillis(),
    val note: String = "",
    val originalAmount: Double? = null,
    val originalCurrency: String? = null,
    val cardId: String? = null
) {
    fun displayAccountName(linkedCardName: String?): String {
        if (!linkedCardName.isNullOrBlank()) return linkedCardName
        val cleaned = accountLabel.trim()
        return cleaned.ifEmpty { "Other Account" }
    }
}
