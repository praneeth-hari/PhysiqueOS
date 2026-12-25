// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

package com.opennutritracker.ont.opennutritracker

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.net.Uri
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent

/**
 * The widgets for the phone's home screen (seam S21). The calories are drawn by upstream's
 * [CalorieWidgetProvider], which hands over to [PhysiqueWidgets], so that a widget someone already
 * placed stays where it is.
 */
abstract class PhysiqueWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) =
        PhysiqueWidgets.update(context, manager, ids, javaClass)

    override fun onAppWidgetOptionsChanged(
        context: Context, manager: AppWidgetManager, id: Int, options: Bundle,
    ) = PhysiqueWidgets.update(context, manager, intArrayOf(id), javaClass)
}

class PhysiqueWaterWidget : PhysiqueWidgetProvider()

class PhysiqueWorkoutWidget : PhysiqueWidgetProvider()

class PhysiqueTodayWidget : PhysiqueWidgetProvider()

/** Logs a drink from a widget, and turns the widgets to the new day. Not exported. */
class PhysiqueWidgetReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_DRINK) {
            WidgetData.addDrink(context, intent.getIntExtra(EXTRA_ML, 0))
        }
        PhysiqueWidgets.updateAll(context)
    }

    companion object {
        const val ACTION_DRINK = "com.praneethhari.physiqueos.DRINK"
        const val ACTION_NEW_DAY = "com.praneethhari.physiqueos.NEW_DAY"
        const val EXTRA_ML = "ml"
    }
}

internal object PhysiqueWidgets {
    private val kinds: Map<Class<out AppWidgetProvider>, WidgetKind> = mapOf(
        CalorieWidgetProvider::class.java to WidgetKind.CALORIES,
        PhysiqueWaterWidget::class.java to WidgetKind.WATER,
        PhysiqueWorkoutWidget::class.java to WidgetKind.WORKOUT,
        PhysiqueTodayWidget::class.java to WidgetKind.TODAY,
    )

    private val spots = listOf(
        R.id.physique_widget_spot_1 to R.id.physique_widget_touch_1,
        R.id.physique_widget_spot_2 to R.id.physique_widget_touch_2,
        R.id.physique_widget_spot_3 to R.id.physique_widget_touch_3,
        R.id.physique_widget_spot_4 to R.id.physique_widget_touch_4,
        R.id.physique_widget_spot_5 to R.id.physique_widget_touch_5,
        R.id.physique_widget_spot_6 to R.id.physique_widget_touch_6,
        R.id.physique_widget_spot_7 to R.id.physique_widget_touch_7,
        R.id.physique_widget_spot_8 to R.id.physique_widget_touch_8,
    )

    fun updateAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        for (provider in kinds.keys) {
            update(context, manager, manager.idsOf(context, provider), provider)
        }
    }

    fun update(
        context: Context, manager: AppWidgetManager, ids: IntArray,
        provider: Class<out AppWidgetProvider>,
    ) {
        if (ids.isEmpty()) return
        val kind = kinds.getValue(provider)
        val data = WidgetData.read(context)
        for (id in ids) {
            val (width, height) = sizeOf(context, manager.getAppWidgetOptions(id), kind)
            manager.updateAppWidget(id, viewsOf(context, data, kind, width, height))
        }
        planNewDay(context, data)
    }

    private fun AppWidgetManager.idsOf(context: Context, provider: Class<*>): IntArray =
        getAppWidgetIds(ComponentName(context, provider))

    /** The room the launcher gives, in dp: narrow and high upright, wide and low on its side. */
    private fun sizeOf(
        context: Context, options: Bundle, kind: WidgetKind,
    ): Pair<Float, Float> {
        val isOnItsSide =
            context.resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
        val width = options.getInt(
            if (isOnItsSide) AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH
            else AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH,
        )
        val height = options.getInt(
            if (isOnItsSide) AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT
            else AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT,
        )
        return if (width > 0 && height > 0) {
            width.coerceIn(100, 900).toFloat() to height.coerceIn(100, 900).toFloat()
        } else {
            kind.width to kind.height
        }
    }

    fun viewsOf(
        context: Context, data: WidgetData, kind: WidgetKind, width: Float, height: Float,
    ): RemoteViews {
        val picture = PhysiqueWidgetArt(context, data).draw(kind, width, height)
        val views = RemoteViews(context.packageName, R.layout.physique_widget)
        views.setImageViewBitmap(R.id.physique_widget_picture, picture.bitmap)
        views.setContentDescription(R.id.physique_widget_picture, picture.description)
        val density = context.resources.displayMetrics.density
        fun px(dp: Float) = (dp * density).toInt().coerceAtLeast(0)
        for ((index, spot) in spots.withIndex()) {
            val (frame, touch) = spot
            val tap = picture.taps.getOrNull(index)
            views.setViewVisibility(
                frame, if (tap == null) View.GONE else View.VISIBLE,
            )
            if (tap == null) continue
            val area = tap.area
            views.setViewPadding(
                frame, px(area.left), px(area.top), px(width - area.right), px(height - area.bottom),
            )
            views.setContentDescription(touch, tap.label)
            views.setOnClickPendingIntent(touch, intentOf(context, tap.tap))
        }
        return views
    }

    private fun intentOf(context: Context, tap: WidgetTap): PendingIntent = when (tap) {
        // The time tells a new tap from Android opening the app again with an old one.
        is WidgetTap.Open -> HomeWidgetLaunchIntent.getActivity(
            context, MainActivity::class.java,
            Uri.parse("physiqueos://widget/${tap.page}?drawn=${System.currentTimeMillis()}"),
        )
        is WidgetTap.Drink -> PendingIntent.getBroadcast(
            context,
            tap.ml,
            Intent(context, PhysiqueWidgetReceiver::class.java)
                .setAction(PhysiqueWidgetReceiver.ACTION_DRINK)
                .putExtra(PhysiqueWidgetReceiver.EXTRA_ML, tap.ml),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }

    /**
     * Draws the widgets again once the day is over. Not to the second, which would take a permission
     * of its own, and without waking the phone: then nobody looks at them.
     */
    private fun planNewDay(context: Context, data: WidgetData) {
        val alarms = context.getSystemService(AlarmManager::class.java) ?: return
        val intent = PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, PhysiqueWidgetReceiver::class.java)
                .setAction(PhysiqueWidgetReceiver.ACTION_NEW_DAY),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val end = data.dayEnd
        if (end == null) {
            alarms.cancel(intent)
        } else {
            alarms.setWindow(AlarmManager.RTC, end.toEpochMilli(), 60_000, intent)
        }
    }
}
