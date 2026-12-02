package com.openexpense.app.data.entities

import androidx.room.Entity
import androidx.room.PrimaryKey
import java.util.UUID

@Entity(tableName = "cards")
data class CardEntity(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val name: String,
    val subtitle: String = "",
    val walletMatch: String = "",
    val defaultCategoryName: String = "",
    val colorHex: String = "FFFFFF",
    val sortOrder: Int = 0
) {
    val effectiveMatchKeyword: String
        get() {
            val custom = walletMatch.trim()
            return (if (custom.isEmpty()) name else custom).lowercase()
        }
}
