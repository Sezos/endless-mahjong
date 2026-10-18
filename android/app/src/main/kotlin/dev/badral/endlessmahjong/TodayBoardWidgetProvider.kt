package dev.badral.endlessmahjong

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** Home-screen widget (1.1): today's board and the streak; tapping opens the game. Data from WidgetService. */
class TodayBoardWidgetProvider : HomeWidgetProvider() {
  override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
    val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
    val done = widgetData.getString("doneDay", "") == today
    val streak = widgetData.getInt("streak", 0)
    for (id in appWidgetIds) {
      val views = RemoteViews(context.packageName, R.layout.today_board_widget).apply {
        setTextViewText(R.id.title, if (done) "Done today" else "Today's board")
        setTextViewText(R.id.body, if (done) "Come back tomorrow for a new one." else "A fresh board is ready.")
        setTextViewText(R.id.footer, if (streak >= 2) "$streak days in a row" else "Big tiles. No timer.")
        // Opens today's board (LaunchActions in the app).
        setOnClickPendingIntent(R.id.root, HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("endlessmahjong://daily?homeWidget")))
      }
      appWidgetManager.updateAppWidget(id, views)
    }
  }
}
