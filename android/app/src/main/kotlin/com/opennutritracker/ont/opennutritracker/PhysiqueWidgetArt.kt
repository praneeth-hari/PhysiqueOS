// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

package com.opennutritracker.ont.opennutritracker

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BlurMaskFilter
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.text.TextPaint
import android.text.TextUtils
import androidx.annotation.ColorInt
import androidx.annotation.DrawableRes
import androidx.core.content.ContextCompat
import androidx.core.graphics.ColorUtils
import androidx.core.graphics.createBitmap
import androidx.core.graphics.withClip
import kotlin.math.PI
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

/** What a tap on a part of a widget does. */
internal sealed interface WidgetTap {
    /** Opens the app at [page], as `WidgetPage` names it on the Dart side. */
    data class Open(val page: String) : WidgetTap

    /** Logs water without opening the app. */
    data class Drink(val ml: Int) : WidgetTap
}

/** Where to tap, in dp, for what. The later of two that overlap is on top. */
internal class TapArea(val area: RectF, val tap: WidgetTap, val label: String)

internal class WidgetPicture(
    val bitmap: Bitmap,
    val taps: List<TapArea>,
    /** All of it in words, for a screen reader. */
    val description: String,
)

/** The widgets there are, each with the size in dp to draw when the launcher names none. */
internal enum class WidgetKind(val width: Float, val height: Float) {
    CALORIES(160f, 160f),
    WATER(160f, 160f),
    WORKOUT(160f, 160f),
    TODAY(330f, 160f),
}

/**
 * Draws the widgets in the look of the app's own cards (`glowCard`, `ArcPainter` and the tiles on
 * Today). They are pictures because a widget's text can only have the phone's own font, and its
 * shapes no share of a goal.
 */
internal class PhysiqueWidgetArt(private val context: Context, private val data: WidgetData) {
    private val textScale = context.resources.configuration.fontScale.coerceIn(0.9f, 1.15f)
    private val taps = mutableListOf<TapArea>()
    private val words = mutableListOf<String>()
    private lateinit var canvas: Canvas

    fun draw(kind: WidgetKind, width: Float, height: Float): WidgetPicture {
        // A launcher takes no widget whose pictures are much larger than its screen.
        val scale = min(
            context.resources.displayMetrics.density,
            sqrt(MAX_PIXELS / (width * height)),
        )
        val bitmap = createBitmap((width * scale).toInt(), (height * scale).toInt())
        canvas = Canvas(bitmap).apply { scale(bitmap.width / width, bitmap.height / height) }
        val all = RectF(0f, 0f, width, height)
        when {
            data.today == null -> closed(all, kind)
            kind == WidgetKind.CALORIES -> calories(all, data.today)
            kind == WidgetKind.WATER -> water(all, data.today)
            kind == WidgetKind.WORKOUT -> workout(all, data.today)
            height >= 270 -> tiles(all, data.today)
            else -> day(all, data.today)
        }
        return WidgetPicture(bitmap, taps, words.joinToString(". "))
    }

    // The widgets.

    /** Before the app has written anything for today. */
    private fun closed(card: RectF, kind: WidgetKind) {
        val (color, icon) = when (kind) {
            WidgetKind.WATER -> WATER to R.drawable.physique_widget_drop
            WidgetKind.WORKOUT -> TRAINING to R.drawable.physique_widget_dumbbell
            else -> FOOD to R.drawable.physique_widget_food
        }
        ground(card, color)
        icon(icon, card.centerX(), card.centerY() - 14, 34f, color)
        text(
            data.openApp, card.centerX(), card.centerY() + 24, 14f, Color.WHITE,
            card.width() - 24, Paint.Align.CENTER,
        )
        taps += TapArea(card, WidgetTap.Open(PAGE_TODAY), data.openApp)
        words += data.openApp
    }

    private fun calories(card: RectF, day: WidgetDay) {
        ground(card, FOOD)
        taps += TapArea(card, WidgetTap.Open(PAGE_TODAY), data.foodTitle)
        if (card.width() < WIDE) {
            gauge(card.centerX(), card.centerY(), min(card.width(), card.height()) - 26, day.food)
        } else {
            val rows = gaugeBeside(card, day.food)
            for ((area, macro) in rows.split(3).zip(day.food.macros)) {
                level(area, macro.share, macro.color, macro.amount, macro.name)
            }
        }
        speak(day.food)
    }

    private fun water(card: RectF, day: WidgetDay) {
        val water = data.water
        ground(card, WATER)
        val share = if (water.goalMl > 0) day.waterMl.toFloat() / water.goalMl else 0f
        waves(card, share)
        head(card, R.drawable.physique_widget_drop, water.title, WATER_LIGHT)
        val amount = water.amountOf(day.waterMl)
        val left = card.left + PAD
        val row = foot(card)
        val base = card.top + if (card.isLow) 60 else 70
        text(amount, left, base, 30f, Color.WHITE, card.width() - 2 * PAD, tight = true)
        if (water.goalMl > 0 && base + 24 <= row.top) {
            val end = text(water.goal, left, base + 20, 13f, WATER_LIGHT, card.width() - 50)
            if (share >= 1) {
                icon(R.drawable.physique_widget_check, end + 12, base + 15.5f, 15f, WATER_LIGHT)
            }
        }
        taps += TapArea(card, WidgetTap.Open(PAGE_TODAY), water.title)
        val buttons = water.drinks.take(if (card.width() < WIDE) 1 else 2)
        val width = (row.width() - 8 * (buttons.size - 1)) / buttons.size
        for ((index, drink) in buttons.withIndex()) {
            val x = row.left + index * (width + 8)
            button(
                RectF(x, row.top, x + width, row.bottom), R.drawable.physique_widget_plus,
                drink.label, WATER, WATER_INK, WidgetTap.Drink(drink.ml),
            )
        }
        words += "${water.title}: $amount ${if (water.goalMl > 0) water.goal else ""}".trim()
    }

    private fun workout(card: RectF, day: WidgetDay) {
        val workout = day.workout
        ground(card, TRAINING)
        taps += TapArea(card, WidgetTap.Open(PAGE_GYM), workout.title)
        head(
            card,
            if (workout.isDone) R.drawable.physique_widget_check
            else R.drawable.physique_widget_dumbbell,
            workout.label,
            TRAINING_LIGHT,
        )
        val room = card.width() - 2 * PAD
        val left = card.left + PAD
        val foot = foot(card)
        val (size, lines) = wrapped(
            workout.title, 21f, room, if (card.width() < WIDE && !card.isLow) 2 else 1,
        )
        var y = card.top + if (card.isLow) 53 else 60
        for (line in lines) {
            text(line, left, y, size, Color.WHITE, room, tight = true)
            y += 24
        }
        if (y <= foot.top) text(workout.detail, left, y - 4, 13f, TRAINING_QUIET, room)
        val button = workout.button
        when {
            button == null -> if (workout.week.isNotEmpty()) week(foot, workout.week)
            card.width() < WIDE || workout.week.isEmpty() -> start(foot, button, workout)
            else -> {
                val split = foot.right - 116
                week(RectF(foot.left, foot.top, split - 14, foot.bottom), workout.week)
                start(RectF(split, foot.top, foot.right, foot.bottom), button, workout)
            }
        }
        speak(workout)
    }

    private fun start(area: RectF, label: String, workout: WidgetWorkout) = button(
        area,
        if (workout.canStart) R.drawable.physique_widget_play else R.drawable.physique_widget_plus,
        label, TRAINING, TRAINING_INK,
        WidgetTap.Open(if (workout.canStart) PAGE_START else PAGE_GYM),
    )

    /** The day in one card: the calories, and beside them protein, water and the workout. */
    private fun day(card: RectF, day: WidgetDay) {
        ground(card, FOOD)
        taps += TapArea(card, WidgetTap.Open(PAGE_TODAY), data.foodTitle)
        val rows = if (card.width() < WIDE) null else gaugeBeside(card, day.food)
        if (rows == null) {
            gauge(card.centerX(), card.centerY(), min(card.width(), card.height()) - 26, day.food)
        } else {
            val (first, second, third) = rows.split(3)
            day.food.macros.firstOrNull()?.let {
                level(first, it.share, it.color, it.amount, it.name)
            }
            val water = data.water
            val drink = water.drinks.firstOrNull()
            level(
                second, if (water.goalMl > 0) day.waterMl.toFloat() / water.goalMl else 0f, WATER,
                water.amountOf(day.waterMl), "${water.title} ${water.goal}".trim(),
                rightSpace = 44f,
            )
            if (drink != null) {
                round(
                    second.right - 18, second.centerY(), R.drawable.physique_widget_plus, WATER,
                    WATER_INK, WidgetTap.Drink(drink.ml), "${water.title}: ${drink.label}",
                    second.buttonRadius, second.height() / 2,
                )
            }
            val workout = day.workout
            level(
                third, if (workout.isDone) 1f else 0f, TRAINING, workout.title, workout.label,
                rightSpace = 44f,
            )
            taps += TapArea(third, WidgetTap.Open(PAGE_GYM), workout.title)
            if (workout.canStart && workout.button != null) {
                round(
                    third.right - 18, third.centerY(), R.drawable.physique_widget_play, TRAINING,
                    TRAINING_INK, WidgetTap.Open(PAGE_START),
                    "${workout.button}: ${workout.title}",
                    third.buttonRadius, third.height() / 2,
                )
            }
            words += "${water.title}: ${water.amountOf(day.waterMl)} ${water.goal}".trim()
            speak(workout)
        }
        speak(day.food)
    }

    /** With room for it, each part of the day has a card of its own. */
    private fun tiles(all: RectF, day: WidgetDay) {
        val gap = 8f
        val middle = all.top + (all.height() - gap) / 2
        val center = all.centerX()
        calories(RectF(all.left, all.top, all.right, middle), day)
        water(RectF(all.left, middle + gap, center - gap / 2, all.bottom), day)
        workout(RectF(center + gap / 2, middle + gap, all.right, all.bottom), day)
    }

    private fun speak(food: WidgetFood) {
        words += "${data.foodTitle}: ${food.left} ${food.label}, ${food.eaten}"
    }

    private fun speak(workout: WidgetWorkout) {
        words += listOf(workout.label, workout.title, workout.detail)
            .filter { it.isNotEmpty() }.joinToString(", ")
    }

    // Their parts.

    private fun ground(card: RectF, @ColorInt color: Int) {
        val inside = RectF(card).apply { inset(0.5f, 0.5f) }
        canvas.drawRoundRect(inside, RADIUS, RADIUS, paint().apply {
            shader = LinearGradient(
                card.right, card.top, card.left, card.bottom,
                ColorUtils.blendARGB(BLACK, color, 0.2f), ColorUtils.blendARGB(BLACK, color, 0.06f),
                Shader.TileMode.CLAMP,
            )
        })
        canvas.drawRoundRect(inside, RADIUS, RADIUS, paint(color, 0.22f).apply {
            style = Paint.Style.STROKE
            strokeWidth = 1f
        })
    }

    /** Where a card has its buttons. */
    private fun foot(card: RectF): RectF {
        val margin = if (card.isLow) 10f else 12f
        val height = if (card.isLow) 34f else 40f
        return RectF(
            card.left + margin, card.bottom - margin - height,
            card.right - margin, card.bottom - margin,
        )
    }

    private val RectF.isLow get() = height() < 150

    private fun head(card: RectF, @DrawableRes icon: Int, title: String, @ColorInt color: Int) {
        icon(icon, card.left + PAD + 8, card.top + 24, 17f, color)
        text(title, card.left + PAD + 22, card.top + 28.5f, 13f, color, card.width() - 54)
    }

    /** The gauge at the start of a wide [card]. Returns the room beside it. */
    private fun gaugeBeside(card: RectF, food: WidgetFood): RectF {
        val size = min(card.height() - 26, card.width() * 0.46f)
        gauge(card.left + 15 + size / 2, card.centerY(), size, food)
        val height = min(card.height() - 30, 168f)
        return RectF(
            card.left + size + 36, card.centerY() - height / 2,
            card.right - 14, card.centerY() + height / 2,
        )
    }

    /** What is left of the day's calories, as an arc open at the bottom, where food is added. */
    private fun gauge(x: Float, middle: Float, size: Float, food: WidgetFood) {
        val width = size * 0.088f
        val radius = (size - width) / 2
        // The open side is lighter, so all of it sits a little higher.
        val y = middle + 1
        val color = if (food.isOver) OVER else FOOD
        val bounds = RectF(x - radius, y - radius, x + radius, y + radius)
        val line = paint(Color.WHITE, 0.12f).apply {
            style = Paint.Style.STROKE
            strokeCap = Paint.Cap.ROUND
            strokeWidth = width
        }
        canvas.drawArc(bounds, 140f, 260f, false, line)
        val sweep = 260 * food.share.coerceIn(0f, 1f)
        if (sweep > 0) {
            line.color = color
            line.alpha = 110
            line.maskFilter = BlurMaskFilter(6f, BlurMaskFilter.Blur.NORMAL)
            canvas.drawArc(bounds, 140f, sweep, false, line)
            line.maskFilter = null
            line.alpha = 255
            canvas.drawArc(bounds, 140f, sweep, false, line)
        }
        val room = 2 * radius - width - 14
        text(
            food.left, x, y + radius * 0.06f, size * 0.235f / textScale, Color.WHITE, room,
            Paint.Align.CENTER, tight = true,
        )
        text(
            food.label, x, y + radius * 0.34f, size * 0.093f / textScale, FOOD_QUIET, room - 8,
            Paint.Align.CENTER,
        )
        val button = (radius * 0.28f).coerceIn(12f, 24f)
        round(
            x, y + radius - button * 0.72f, R.drawable.physique_widget_plus, FOOD, FOOD_INK,
            WidgetTap.Open(PAGE_ADD), data.addFood, button,
        )
    }

    private val RectF.buttonRadius get() = min(17f, height() / 2 - 2)

    /** A share of a goal as an upright bar, with its number and name beside it. */
    private fun level(
        area: RectF, share: Float, @ColorInt color: Int, value: String, name: String,
        rightSpace: Float = 0f,
    ) {
        val height = min(area.height() - 8, 36f)
        val bar = RectF(
            area.left, area.centerY() - height / 2, area.left + 6, area.centerY() + height / 2,
        )
        canvas.withClip(Path().apply { addRoundRect(bar, 3f, 3f, Path.Direction.CW) }) {
            drawRect(bar, paint(Color.WHITE, 0.14f))
            val top = bar.bottom - bar.height() * share.coerceIn(0f, 1f)
            drawRect(RectF(bar.left, top, bar.right, bar.bottom), paint(color))
        }
        val room = area.width() - 16 - rightSpace
        val isLow = area.height() < 40
        text(
            value, bar.right + 11, area.centerY() - 1.5f, if (isLow) 13f else 15f, Color.WHITE,
            room,
        )
        text(
            name, bar.right + 11, area.centerY() + if (isLow) 11.5f else 14.5f,
            if (isLow) 10.5f else 12f, FOOD_QUIET, room,
        )
    }

    /** Water that stands as high in the [card] as the [share] of the goal that was drunk. */
    private fun waves(card: RectF, share: Float) {
        if (share <= 0) return
        val top = card.bottom - card.height() * 0.88f * share.coerceIn(0.08f, 1f)
        fun wave(phase: Double, lift: Float) = Path().apply {
            moveTo(card.left, card.bottom)
            var x = card.left
            while (x <= card.right + 4) {
                val turn = phase + (x - card.left) / card.width() * 2 * PI
                lineTo(x, top + lift + 4.5f * sin(turn).toFloat())
                x += 4
            }
            lineTo(card.right + 4, card.bottom)
            close()
        }
        val inside = RectF(card).apply { inset(1f, 1f) }
        canvas.withClip(
            Path().apply { addRoundRect(inside, RADIUS - 1, RADIUS - 1, Path.Direction.CW) },
        ) {
            drawPath(wave(2.6, -4f), paint(WATER_BACK))
            drawPath(wave(0.0, 4f), paint(WATER_FRONT))
        }
    }

    /** The training week as seven days: done, missed, still to come, or rest. */
    private fun week(area: RectF, days: List<WidgetWeekDay>) {
        val step = area.width() / days.size
        val size = min(step - 3, 17f)
        val y = area.bottom - size / 2 - 2
        for ((index, day) in days.withIndex()) {
            val x = area.left + step * (index + 0.5f)
            text(
                day.letter, x, y - size / 2 - 6, 11f,
                if (day.isToday) Color.WHITE else TRAINING_QUIET, step, Paint.Align.CENTER,
            )
            when (day.state) {
                "done" -> {
                    canvas.drawCircle(x, y, size / 2, paint(TRAINING))
                    icon(R.drawable.physique_widget_check, x, y, size * 0.78f, TRAINING_INK)
                }
                "planned", "missed" -> canvas.drawCircle(
                    x, y, size / 2 - 1,
                    paint(if (day.state == "missed") TRAINING_QUIET else TRAINING).apply {
                        style = Paint.Style.STROKE
                        strokeWidth = 1.6f
                        if (day.state == "missed") alpha = 110
                    },
                )
                else -> canvas.drawCircle(x, y, 2f, paint(TRAINING_QUIET, 0.7f))
            }
        }
    }

    private fun button(
        area: RectF, @DrawableRes icon: Int, label: String, @ColorInt color: Int,
        @ColorInt ink: Int, tap: WidgetTap,
    ) {
        canvas.drawRoundRect(area, area.height() / 2, area.height() / 2, paint(color))
        val room = area.width() - 48
        val type = type(15f)
        fit(label, type, room)
        val width = min(type.measureText(label), room)
        val start = area.centerX() - (width + 20) / 2
        icon(icon, start + 7, area.centerY(), 17f, ink)
        text(label, start + 20, area.centerY() + 5.3f, 15f, ink, room)
        val taller = RectF(area).apply { inset(0f, -4f) }
        taps += TapArea(taller, tap, label)
    }

    private fun round(
        x: Float, y: Float, @DrawableRes icon: Int, @ColorInt color: Int, @ColorInt ink: Int,
        tap: WidgetTap, label: String, radius: Float, room: Float = 24f,
    ) {
        canvas.drawCircle(x, y, radius, paint(color))
        icon(icon, x, y, radius * 1.15f, ink)
        // As large as a finger needs, if there is [room] before the next one.
        val reach = maxOf(radius, min(room, 24f))
        taps += TapArea(RectF(x - reach, y - reach, x + reach, y + reach), tap, label)
    }

    // The pen.

    private fun paint(@ColorInt color: Int = Color.BLACK, opacity: Float = 1f) =
        Paint(Paint.ANTI_ALIAS_FLAG).apply {
            this.color = ColorUtils.setAlphaComponent(color, (opacity * 255).toInt())
        }

    private fun icon(
        @DrawableRes id: Int, x: Float, y: Float, size: Float, @ColorInt color: Int,
    ) {
        val drawable = ContextCompat.getDrawable(context, id)?.mutate() ?: return
        drawable.setTint(color)
        // Whole numbers are all it takes, so it is drawn large and made small.
        canvas.save()
        canvas.translate(x - size / 2, y - size / 2)
        canvas.scale(size / 96, size / 96)
        drawable.setBounds(0, 0, 96, 96)
        drawable.draw(canvas)
        canvas.restore()
    }

    private fun type(size: Float, tight: Boolean = false) =
        TextPaint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG).apply {
            typeface = font(context)
            textSize = size * textScale
            letterSpacing = if (tight) -0.03f else -0.012f
        }

    /** Makes [type] smaller until [words] fit, down to three quarters of its size. */
    private fun fit(words: String, type: TextPaint, room: Float) {
        val width = type.measureText(words)
        if (width > room) type.textSize *= (room / width).coerceAtLeast(0.75f)
    }

    /** Returns where the text ends. */
    private fun text(
        words: String, x: Float, y: Float, size: Float, @ColorInt color: Int, room: Float,
        align: Paint.Align = Paint.Align.LEFT, tight: Boolean = false,
    ): Float {
        val type = type(size, tight)
        type.color = color
        type.textAlign = align
        fit(words, type, room)
        val shown = TextUtils.ellipsize(words, type, room + 0.5f, TextUtils.TruncateAt.END)
        canvas.drawText(shown, 0, shown.length, x, y, type)
        return x + type.measureText(shown, 0, shown.length)
    }

    /** [words] on up to [lines] lines, and the size up to [largest] at which they fit. */
    private fun wrapped(
        words: String, largest: Float, room: Float, lines: Int,
    ): Pair<Float, List<String>> {
        var size = largest
        while (true) {
            val type = type(size, tight = true)
            val result = broken(words, type, room, lines)
            if (size <= 16 || result.all { type.measureText(it) <= room }) return size to result
            size -= 1
        }
    }

    /** [words] on up to [lines] lines, broken between words. */
    private fun broken(words: String, type: TextPaint, room: Float, lines: Int): List<String> {
        val result = mutableListOf("")
        for (word in words.split(' ')) {
            val longer = "${result.last()} $word".trim()
            if (result.last().isEmpty() || type.measureText(longer) <= room || result.size == lines) {
                result[result.lastIndex] = longer
            } else {
                result += word
            }
        }
        return result
    }

    private fun RectF.split(count: Int): List<RectF> = List(count) {
        RectF(left, top + height() / count * it, right, top + height() / count * (it + 1))
    }

    companion object {
        const val PAGE_TODAY = "today"
        const val PAGE_GYM = "gym"
        const val PAGE_ADD = "add"
        const val PAGE_START = "start"

        /** From here on there is room beside the calories. */
        private const val WIDE = 250f
        private const val PAD = 16f
        private const val RADIUS = 26f
        private const val MAX_PIXELS = 1_300_000f

        // The app's own colours (docs/physiqueos/BRAND.md).
        private val BLACK = Color.parseColor("#08090B")
        val FOOD = Color.parseColor("#B8F03A")
        private val FOOD_QUIET = Color.parseColor("#B4BCA6")
        private val FOOD_INK = Color.parseColor("#131A04")
        private val OVER = Color.parseColor("#FF5A5F")
        val WATER = Color.parseColor("#2F9BFF")
        private val WATER_LIGHT = Color.parseColor("#C4E3FF")
        private val WATER_BACK = Color.parseColor("#103F7C")
        private val WATER_FRONT = Color.parseColor("#1457A6")
        private val WATER_INK = Color.parseColor("#04111F")
        val TRAINING = Color.parseColor("#FF7A21")
        private val TRAINING_LIGHT = Color.parseColor("#FFB483")
        private val TRAINING_QUIET = Color.parseColor("#C8B4A8")
        private val TRAINING_INK = Color.parseColor("#1D0B00")

        @Volatile
        private var font: Typeface? = null

        /** The app's Inter, in its calm middle weight. */
        private fun font(context: Context): Typeface = font ?: (
            runCatching {
                Typeface.Builder(
                    context.assets, "flutter_assets/assets/physiqueos/fonts/Inter.ttf",
                ).setFontVariationSettings("'wght' 500").build()
            }.getOrNull() ?: Typeface.create("sans-serif-medium", Typeface.NORMAL)
        ).also { font = it }
    }
}
