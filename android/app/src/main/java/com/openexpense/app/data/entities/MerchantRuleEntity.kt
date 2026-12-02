package com.openexpense.app.data.entities

import androidx.room.Entity
import androidx.room.PrimaryKey
import java.util.UUID

@Entity(tableName = "merchant_rules")
data class MerchantRuleEntity(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val keyword: String,
    val categoryName: String,
    val createdAtMillis: Long = System.currentTimeMillis()
)
