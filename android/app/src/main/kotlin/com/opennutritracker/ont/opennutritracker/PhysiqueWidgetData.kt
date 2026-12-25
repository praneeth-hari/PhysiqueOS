// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

package com.opennutritracker.ont.opennutritracker

import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import androidx.core.content.edit
import java.text.DecimalFormat
import java.text.DecimalFormatSymbols
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.util.Locale
import kotlin.math.roundToInt
import org.json.JSONArray
import org.json.JSONObject

internal class WidgetMacro(json: JSONObject, val color: Int) {
    val name: String = json.optString("name")
    val amount: String = json.optString("amount")
    val share = json.optDouble("share", 0.0).toFloat()
}

internal class WidgetFood(json: JSONObject) {
    val left: String = json.optString("left")
    val label: String = json.optString("label")
    val eaten: String = json.optString("eaten")
    val share = json.optDouble("share", 0.0).toFloat()
    val isOver = json.optBoolean("isOver")

    /** Protein, carbs and fat, in the colours of the card on Today. */
    val macros: List<WidgetMacro> =
        json.optJSONArray("macros").objects().zip(MACRO_COLORS, ::WidgetMacro)

    private companion object {
        val MACRO_COLORS = listOf("#37C99A", "#F0A72B", "#FF7C62").map(Color::parseColor)
    }
}

internal class WidgetWeekDay(json: JSONObject) {
    val letter: String = json.optString("letter")

    /** "done", "missed", "planned" or "rest". */
    val state: String = json.optString("state")
    val isToday = json.optBoolean("isToday")
}

internal class WidgetWorkout(json: JSONObject) {
    val label: String = json.optString("label")
    val title: String = json.optString("title")
    val detail: String = json.optString("detail")
    val isDone = json.optBoolean("isDone")

    /** Whether the button starts or continues a workout; else it only opens the Gym. */
    val canStart = json.optBoolean("canStart")
    val button: String? = json.optString("button").ifEmpty { null }
    val week: List<WidgetWeekDay> = json.optJSONArray("week").objects().map(::WidgetWeekDay)
}

internal class WidgetDrink(json: JSONObject) {
    val ml = json.optInt("ml")
    val label: String = json.optString("label")
}

internal class WidgetWater(json: JSONObject, language: String) {
    val title: String = json.optString("title")
    val goalMl = json.optInt("goalMl")
    val goal: String = json.optString("goal")
    val drinks: List<WidgetDrink> = json.optJSONArray("drinks").objects().map(::WidgetDrink)

    private val isImperial = json.optBoolean("isImperial")
    private val number =
        DecimalFormat("#,##0.##", DecimalFormatSymbols(Locale.forLanguageTag(language)))

    /** As `formatWater` writes it in the app. */
    fun amountOf(ml: Int): String = when {
        isImperial -> "${number.format((ml / ML_PER_FL_OZ).roundToInt())} fl.oz"
        ml < 1000 -> "${number.format(ml)} ml"
        else -> "${number.format(ml / 1000.0)} L"
    }

    private companion object {
        const val ML_PER_FL_OZ = 29.5735
    }
}

internal class WidgetDay(val food: WidgetFood, val waterMl: Int, val workout: WidgetWorkout)

/**
 * What the app wrote for its widgets (`lib/physiqueos/features/home_widgets/`): today and the days
 * after it, so a widget is right also when the app was not opened yet. With it the water logged on
 * a widget since, which the app takes over when it is next opened.
 */
internal class WidgetData private constructor(
    json: JSONObject,
    drinks: List<JSONObject>,
    now: Instant,
) {
    private val offsetMinutes = json.optLong("offsetMinutes")
    private val day = dayOf(now)

    val openApp: String = json.optString("openApp").ifEmpty { "Open the app" }
    val addFood: String = json.optString("addFood")
    val foodTitle: String = json.optString("foodTitle")
    val water = WidgetWater(
        json.optJSONObject("water") ?: JSONObject(), json.optString("language", "en"),
    )

    /** Null when the app has to be opened first. */
    val today: WidgetDay? = json.optJSONArray("days").objects()
        .firstOrNull { it.optString("day") == day.toString() }
        ?.let { stored ->
            WidgetDay(
                WidgetFood(stored.optJSONObject("food") ?: JSONObject()),
                stored.optInt("waterMl") + drinks.sumOf {
                    val at = Instant.ofEpochMilli(it.optLong("at"))
                    if (dayOf(at) == day) it.optInt("ml") else 0
                },
                WidgetWorkout(stored.optJSONObject("workout") ?: JSONObject()),
            )
        }

    /** When the numbers of today end. Null when there are none. */
    val dayEnd: Instant? = if (today == null) null else {
        day.plusDays(1).atStartOfDay(ZoneId.systemDefault()).toInstant()
            .plusSeconds(offsetMinutes * 60 + 1)
    }

    /** The day a moment counts for, as `DayBoundaryCalc` has it. */
    private fun dayOf(moment: Instant): LocalDate =
        moment.minusSeconds(offsetMinutes * 60).atZone(ZoneId.systemDefault()).toLocalDate()

    companion object {
        /** The file home_widget keeps its values in. */
        private const val FILE = "HomeWidgetPreferences"

        // The same names as in `widget_store.dart`.
        const val NUMBERS = "physiqueos_widgets"
        const val DRINKS = "physiqueos_widget_drinks"

        /** Nobody drinks this often before opening the app: a pocket does. */
        private const val MOST_DRINKS = 60

        private fun file(context: Context): SharedPreferences =
            context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

        fun read(context: Context, now: Instant = Instant.now()): WidgetData {
            val file = file(context)
            val json = runCatching { JSONObject(file.getString(NUMBERS, null) ?: "{}") }
            return WidgetData(json.getOrDefault(JSONObject()), drinks(file).objects(), now)
        }

        private fun drinks(file: SharedPreferences): JSONArray =
            runCatching { JSONArray(file.getString(DRINKS, null) ?: "[]") }
                .getOrDefault(JSONArray())

        /** Keeps a drink for the app to log. The id keeps it from being logged twice. */
        fun addDrink(context: Context, ml: Int, now: Instant = Instant.now()) {
            val file = file(context)
            val drinks = drinks(file)
            if (ml !in 1..5000 || drinks.length() >= MOST_DRINKS) return
            val at = now.toEpochMilli()
            drinks.put(
                JSONObject().put("id", "widget-$at-${drinks.length()}").put("at", at).put("ml", ml),
            )
            file.edit(commit = true) { putString(DRINKS, drinks.toString()) }
        }
    }
}

private fun JSONArray?.objects(): List<JSONObject> =
    if (this == null) emptyList() else List(length(), ::optJSONObject).filterNotNull()
