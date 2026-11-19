package com.calderodecuentos.caldero_app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.BitmapFactory
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.io.File

/**
 * Widget «El cuento de esta noche» (docs/31, B10). La app guarda el cuento elegido para hoy (título, para quién y la
 * portada dibujada) cada vez que se abre; el widget solo lo enseña. Al tocarlo se abre la app en la ficha de ese
 * cuento (`mininoches://tonight?story=paquete:premisa`).
 */
class TonightWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val story = widgetData.getString("tonight_story", null)
        val title = widgetData.getString("tonight_title", null)
        val sub = widgetData.getString("tonight_sub", null)
        val cover = widgetData.getString("tonight_cover", null)
        val uri = Uri.parse(
            if (story == null) "mininoches://tonight" else "mininoches://tonight?story=" + Uri.encode(story)
        )
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.tonight_widget)
            if (title != null) views.setTextViewText(R.id.widget_title, title)
            if (sub != null) views.setTextViewText(R.id.widget_sub, sub)
            if (cover != null) {
                try {
                    val file = File(cover)
                    if (file.exists()) {
                        BitmapFactory.decodeFile(file.absolutePath)?.let {
                            views.setImageViewBitmap(R.id.widget_cover, it)
                        }
                    }
                } catch (_: Exception) {
                    // sin portada: queda el ícono de la app
                }
            }
            views.setOnClickPendingIntent(
                R.id.widget_root,
                HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, uri)
            )
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
