package com.openexpense.app.data.entities

import androidx.room.Entity
import androidx.room.ForeignKey
import androidx.room.Index
import androidx.room.PrimaryKey
import java.util.UUID

@Entity(
    tableName = "bank_parse_rules",
    foreignKeys = [
        ForeignKey(
            entity = CardEntity::class,
            parentColumns = ["id"],
            childColumns = ["cardId"],
            onDelete = ForeignKey.SET_NULL
        )
    ],
    indices = [Index("cardId")]
)
data class BankParseRuleEntity(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val name: String,
    val triggerKeyword: String,
    val amountRegex: String = "",
    val merchantRegex: String = "",
    val isIncome: Boolean = false,
    val cardId: String? = null,
    val defaultCategoryName: String = ""
)
