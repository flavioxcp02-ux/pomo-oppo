package app.pomooppo;

import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.os.SystemClock;
import android.view.View;
import android.widget.RemoteViews;

import org.json.JSONObject;

/**
 * The home-screen widget: Oppo (or the chosen pal) working, napping or waiting, with a live countdown while a
 * session runs. It's redrawn from the same plan the page sends for the alarms (see {@link Alarms#apply}).
 */
public class OppoWidget extends AppWidgetProvider {
    @Override
    public void onUpdate(Context c, AppWidgetManager m, int[] ids) {
        refresh(c);
    }

    /** Redraws every Pomo Oppo widget from the last plan. */
    static void refresh(Context c) {
        AppWidgetManager m = AppWidgetManager.getInstance(c);
        int[] ids = m.getAppWidgetIds(new ComponentName(c, OppoWidget.class));
        if (ids.length == 0) return;
        m.updateAppWidget(ids, build(c, Alarms.lastPlan(c)));
    }

    /** The widget's views for a plan. */
    static RemoteViews build(Context c, JSONObject p) {
        RemoteViews v = new RemoteViews(c.getPackageName(), R.layout.oppo_widget);
        v.setOnClickPendingIntent(R.id.widget_root, Alarms.openApp(c));

        long now = System.currentTimeMillis();
        String animal = p.optString("animal", "opossum");
        String phase = p.optString("phase", "focus");
        boolean running = p.optBoolean("running") && p.optLong("endAt") > now;
        boolean ended = p.optBoolean("ended");
        String mood = ended || !running ? "idle" : "focus".equals(phase) ? "focus" : "rest";
        v.setImageViewResource(R.id.widget_art, art(c, animal, mood));

        JSONObject labels = p.optJSONObject("widgetLabels");
        String key = ended ? "done" : "focus".equals(phase) ? "focus" : "longBreak".equals(phase) ? "longBreak" : "break";
        String fallback = ended ? "DONE!" : "focus".equals(phase) ? "FOCUS" : "longBreak".equals(phase) ? "LONG BREAK" : "BREAK";
        String label = labels != null ? labels.optString(key, fallback) : fallback;
        if (!running && !ended && p.optBoolean("paused")) label = labels != null ? labels.optString("paused", "PAUSED") : "PAUSED";
        v.setTextViewText(R.id.widget_label, label);

        if (ended) {
            v.setViewVisibility(R.id.widget_clock, View.GONE);
        } else {
            v.setViewVisibility(R.id.widget_clock, View.VISIBLE);
            long left = running ? p.optLong("endAt") - now : Math.max(0, p.optLong("remainingMs"));
            // A countdown chronometer: counts down to `base`, live while running, frozen otherwise.
            v.setChronometer(R.id.widget_clock, SystemClock.elapsedRealtime() + left, null, running);
            v.setChronometerCountDown(R.id.widget_clock, true);
        }
        v.setTextViewText(R.id.widget_today, p.optString("todayText", "0M"));
        return v;
    }

    private static int art(Context c, String animal, String mood) {
        int id = c.getResources().getIdentifier("widget_" + animal + "_" + mood, "drawable", c.getPackageName());
        return id != 0 ? id : R.drawable.widget_opossum_idle;
    }
}
