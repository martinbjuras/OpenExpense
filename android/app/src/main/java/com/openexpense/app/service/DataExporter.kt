package com.openexpense.app.service

import android.content.Context
import android.content.Intent
import androidx.core.content.FileProvider
import com.openexpense.app.data.entities.CardEntity
import com.openexpense.app.data.entities.CategoryEntity
import com.openexpense.app.data.entities.ExpenseEntity
import com.openexpense.app.data.entities.IncomeEntryEntity
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

object DataExporter {
    private fun isoFormat(millis: Long): String {
        val sdf = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'", Locale.US)
        sdf.timeZone = TimeZone.getTimeZone("UTC")
        return sdf.format(Date(millis))
    }

    fun makeCSV(
        expenses: List<ExpenseEntity>,
        income: List<IncomeEntryEntity>,
        categoriesById: Map<String, CategoryEntity>,
        cardsById: Map<String, CardEntity>
    ): String {
        val lines = mutableListOf(
            "Type,Date,Amount,MerchantOrSource,CategoryOrAccount,Card,AutoLogged,Note"
        )

        for (item in expenses.sortedByDescending { it.dateMillis }) {
            val catName = item.categoryId?.let { categoriesById[it]?.name } ?: "Other"
            val cardName = item.cardId?.let { cardsById[it]?.name } ?: item.cardName.orEmpty()
            val row = listOf(
                "Expense",
                isoFormat(item.dateMillis),
                String.format(Locale.US, "%.2f", item.amount),
                escapeCSV(item.merchant),
                escapeCSV(catName),
                escapeCSV(cardName),
                item.isAutoLogged.toString(),
                escapeCSV(item.note)
            ).joinToString(",")
            lines.add(row)
        }

        for (entry in income.sortedByDescending { it.dateMillis }) {
            val cardName = entry.cardId?.let { cardsById[it]?.name }
            val row = listOf(
                "Income",
                isoFormat(entry.dateMillis),
                String.format(Locale.US, "%.2f", entry.amount),
                escapeCSV(entry.source),
                escapeCSV(entry.displayAccountName(cardName)),
                "",
                "false",
                escapeCSV(entry.note)
            ).joinToString(",")
            lines.add(row)
        }

        return lines.joinToString("\n")
    }

    fun makeJSON(
        expenses: List<ExpenseEntity>,
        income: List<IncomeEntryEntity>,
        categoriesById: Map<String, CategoryEntity>,
        cardsById: Map<String, CardEntity>,
        currencyCode: String
    ): String {
        val root = JSONObject()
        root.put("exportedAt", isoFormat(System.currentTimeMillis()))
        root.put("currency", currencyCode)

        val expArray = JSONArray()
        for (item in expenses.sortedByDescending { it.dateMillis }) {
            val obj = JSONObject()
            obj.put("id", item.id)
            obj.put("date", isoFormat(item.dateMillis))
            obj.put("amount", item.amount)
            obj.put("merchant", item.merchant)
            obj.put("category", item.categoryId?.let { categoriesById[it]?.name } ?: "Other")
            obj.put("cardName", item.cardId?.let { cardsById[it]?.name } ?: item.cardName ?: JSONObject.NULL)
            obj.put("isAutoLogged", item.isAutoLogged)
            obj.put("note", item.note)
            expArray.put(obj)
        }
        root.put("expenses", expArray)

        val incArray = JSONArray()
        for (entry in income.sortedByDescending { it.dateMillis }) {
            val cardName = entry.cardId?.let { cardsById[it]?.name }
            val obj = JSONObject()
            obj.put("id", entry.id)
            obj.put("date", isoFormat(entry.dateMillis))
            obj.put("amount", entry.amount)
            obj.put("source", entry.source)
            obj.put("accountLabel", entry.displayAccountName(cardName))
            obj.put("note", entry.note)
            incArray.put(obj)
        }
        root.put("income", incArray)

        return root.toString(2)
    }

    fun shareFile(context: Context, content: String, filename: String, mimeType: String) {
        val exportDir = File(context.cacheDir, "exports").apply { mkdirs() }
        val file = File(exportDir, filename)
        file.writeText(content)
        val uri = FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", file)
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = mimeType
            putExtra(Intent.EXTRA_STREAM, uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        context.startActivity(Intent.createChooser(intent, "Export OpenExpense Data"))
    }

    private fun escapeCSV(value: String): String {
        val needsQuotes = value.contains(',') || value.contains('"') || value.contains('\n')
        if (!needsQuotes) return value
        return "\"${value.replace("\"", "\"\"")}\""
    }
}
