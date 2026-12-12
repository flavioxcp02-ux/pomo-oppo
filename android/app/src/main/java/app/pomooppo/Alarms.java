package app.pomooppo;

import android.app.AlarmManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.media.AudioAttributes;
import android.net.Uri;
import android.os.Build;
import android.widget.RemoteViews;

import org.json.JSONObject;

/**
 * Notifications and alarms. The page tells us (through {@link #apply}) when the current session ends and when
 * today's goal is checked; we set an alarm for each, so they ring even if the app is closed or the phone asleep.
 */
final class Alarms {
    static final String CH_TIMER = "timer", CH_FOCUS = "focus_done", CH_BREAK = "break_done", CH_DRAMA = "drama";
    static final int ID_ONGOING = 1, ID_END = 2, ID_DRAMA = 3;
    private static final int RC_END = 10, RC_DRAMA = 11, RC_OPEN = 12, RC_TICK = 13;
    /** How often the progress bar in the countdown notification moves on. */
    private static final long TICK_MS = 15_000;
    static final String ACTION_TICK = "app.pomooppo.TICK";
    private static final String PREFS = "alarms", KEY_PLAN = "plan";

    private Alarms() {}

    static void createChannels(Context c) {
        NotificationManager nm = c.getSystemService(NotificationManager.class);
        AudioAttributes audio = new AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_NOTIFICATION_EVENT)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build();

        NotificationChannel timer = new NotificationChannel(CH_TIMER, c.getString(R.string.ch_timer), NotificationManager.IMPORTANCE_LOW);
        timer.setDescription(c.getString(R.string.ch_timer_desc));
        timer.setShowBadge(false);
        nm.createNotificationChannel(timer);

        NotificationChannel focus = new NotificationChannel(CH_FOCUS, c.getString(R.string.ch_focus), NotificationManager.IMPORTANCE_HIGH);
        focus.setDescription(c.getString(R.string.ch_focus_desc));
        focus.setSound(sound(c, R.raw.focus_done), audio);
        focus.enableVibration(true);
        nm.createNotificationChannel(focus);

        NotificationChannel brk = new NotificationChannel(CH_BREAK, c.getString(R.string.ch_break), NotificationManager.IMPORTANCE_HIGH);
        brk.setDescription(c.getString(R.string.ch_break_desc));
        brk.setSound(sound(c, R.raw.break_done), audio);
        brk.enableVibration(true);
        nm.createNotificationChannel(brk);

        NotificationChannel drama = new NotificationChannel(CH_DRAMA, c.getString(R.string.ch_drama), NotificationManager.IMPORTANCE_DEFAULT);
        drama.setDescription(c.getString(R.string.ch_drama_desc));
        drama.setSound(sound(c, R.raw.drama), audio);
        nm.createNotificationChannel(drama);
    }

    private static Uri sound(Context c, int res) {
        return Uri.parse("android.resource://" + c.getPackageName() + "/" + res);
    }

    /** Opens the app (and brings an existing one to the front). */
    static PendingIntent openApp(Context c) {
        Intent i = new Intent(c, MainActivity.class).setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_SINGLE_TOP);
        return PendingIntent.getActivity(c, RC_OPEN, i, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    /**
     * Applies a plan from the page: {background, running, endAt, ongoingTitle, endTitle, endBody, endChannel,
     * deadlineAt, deadlineTitle, deadlineBody}. Times are epoch milliseconds; 0 means "none".
     */
    static void apply(Context c, String json) {
        c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString(KEY_PLAN, json).commit();
        try {
            schedule(c, new JSONObject(json));
        } catch (Exception e) {
            android.util.Log.w("PomoOppo", "bad plan", e);
        }
        OppoWidget.refresh(c);
    }

    /** The last plan the page sent (an empty one before the app's first run). */
    static JSONObject lastPlan(Context c) {
        try {
            return new JSONObject(c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY_PLAN, "{}"));
        } catch (Exception e) {
            return new JSONObject();
        }
    }

    /** After a restart or an update: alarms are wiped by Android, so set them again from the last plan. */
    static void restore(Context c) {
        String json = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY_PLAN, null);
        if (json == null) return;
        try {
            JSONObject plan = new JSONObject(json);
            plan.put("background", true);  // the app isn't open after a restart
            schedule(c, plan);
        } catch (Exception e) {
            android.util.Log.w("PomoOppo", "bad saved plan", e);
        }
        OppoWidget.refresh(c);
    }

    private static void schedule(Context c, JSONObject p) {
        createChannels(c);
        AlarmManager am = c.getSystemService(AlarmManager.class);
        NotificationManager nm = c.getSystemService(NotificationManager.class);
        long now = System.currentTimeMillis();
        boolean background = p.optBoolean("background");

        // While the app is open it rings and shows the screens itself; alarms are only for when it isn't.
        long endAt = p.optLong("endAt");
        PendingIntent end = alarmIntent(c, RC_END, ID_END, p.optString("endChannel", CH_FOCUS),
                p.optString("endTitle"), p.optString("endBody"));
        am.cancel(end);
        if (background && endAt > now) setAlarm(am, endAt, end);

        long deadlineAt = p.optLong("deadlineAt");
        PendingIntent drama = alarmIntent(c, RC_DRAMA, ID_DRAMA, CH_DRAMA, p.optString("deadlineTitle"), p.optString("deadlineBody"));
        am.cancel(drama);
        if (background && deadlineAt > now) setAlarm(am, deadlineAt, drama);

        // A live countdown in the notification shade while a session runs and the app is in the background,
        // with Oppo walking along a bar as the session goes on (moved on every TICK_MS by a quiet alarm).
        PendingIntent tick = tickIntent(c);
        am.cancel(tick);
        if (background && p.optBoolean("running") && endAt > now) {
            notifySafely(nm, ID_ONGOING, ongoing(c, p, now));
            if (endAt - now > TICK_MS / 3) setTick(am, Math.min(now + TICK_MS, endAt - 1000), tick);
        } else {
            nm.cancel(ID_ONGOING);
        }
        if (!background) {  // back in the app: its own screens take over
            nm.cancel(ID_END);
            nm.cancel(ID_DRAMA);
        }
    }

    /** The countdown notification for a running session. */
    private static Notification ongoing(Context c, JSONObject p, long now) {
        long endAt = p.optLong("endAt"), total = p.optLong("totalMs");
        double progress = total > 0 ? 1 - (double) (endAt - now) / total : 0;
        RemoteViews view = new RemoteViews(c.getPackageName(), R.layout.notification_progress);
        view.setTextViewText(R.id.notif_title, p.optString("ongoingTitle"));
        // How much of the session is done, out of its length: a clock counting up from the session's start.
        if (total > 0) {
            long done = Math.max(0, Math.min(total, total - (endAt - now)));
            view.setChronometer(R.id.notif_done, android.os.SystemClock.elapsedRealtime() - done,
                    "%s / " + clock(total), true);
        }
        view.setViewVisibility(R.id.notif_done, total > 0 ? android.view.View.VISIBLE : android.view.View.GONE);
        view.setImageViewBitmap(R.id.notif_bar, ProgressArt.draw(c, progress));
        int percent = (int) Math.round(Math.max(0, Math.min(1, progress)) * 100);
        view.setContentDescription(R.id.notif_bar, percent + "% done");
        android.util.Log.i("PomoOppo", "notification progress " + percent);
        Notification.Builder b = new Notification.Builder(c, CH_TIMER)
                .setSmallIcon(R.drawable.ic_stat_oppo)
                .setColor(0xFFA44A3F)
                .setContentTitle(p.optString("ongoingTitle"))  // for screen readers and the lock screen
                .setContentText(total > 0 ? clock(Math.max(0, total - (endAt - now))) + " / " + clock(total) : percent + "% done")
                .setStyle(new Notification.DecoratedCustomViewStyle())
                .setCustomContentView(view)
                .setCustomBigContentView(view)
                .setShowWhen(false)  // the time is in the content: done / total
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setCategory(Notification.CATEGORY_PROGRESS)
                .setContentIntent(openApp(c));
        if (Build.VERSION.SDK_INT >= 31) b.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE);
        return b.build();
    }

    /** A duration as the app shows it: 25:00, or 1:30:00 past an hour. */
    static String clock(long ms) {
        long s = Math.round(ms / 1000.0), h = s / 3600, m = (s % 3600) / 60, sec = s % 60;
        return h > 0 ? String.format(java.util.Locale.ROOT, "%d:%02d:%02d", h, m, sec)
                : String.format(java.util.Locale.ROOT, "%02d:%02d", m, sec);
    }

    /** The progress alarm fired: move the bar on (and set the next one) if the session is still running. */
    static void tick(Context c) {
        JSONObject p = lastPlan(c);
        if (!p.optBoolean("background") || !p.optBoolean("running")) return;
        long now = System.currentTimeMillis(), endAt = p.optLong("endAt");
        if (endAt <= now) return;
        notifySafely(c.getSystemService(NotificationManager.class), ID_ONGOING, ongoing(c, p, now));
        if (endAt - now > TICK_MS / 3) setTick(c.getSystemService(AlarmManager.class), Math.min(now + TICK_MS, endAt - 1000), tickIntent(c));
    }

    private static PendingIntent tickIntent(Context c) {
        Intent i = new Intent(c, AlarmReceiver.class).setAction(ACTION_TICK);
        return PendingIntent.getBroadcast(c, RC_TICK, i, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    /** A quiet alarm: it doesn't wake the phone; while the screen is off it waits until it's back on. */
    private static void setTick(AlarmManager am, long at, PendingIntent pi) {
        boolean exact = Build.VERSION.SDK_INT < 31 || am.canScheduleExactAlarms();
        try {
            if (exact) am.setExact(AlarmManager.RTC, at, pi);
            else am.set(AlarmManager.RTC, at, pi);
        } catch (SecurityException e) {
            am.set(AlarmManager.RTC, at, pi);
        }
    }

    private static PendingIntent alarmIntent(Context c, int requestCode, int id, String channel, String title, String body) {
        Intent i = new Intent(c, AlarmReceiver.class)
                .putExtra("id", id).putExtra("channel", channel).putExtra("title", title).putExtra("body", body);
        return PendingIntent.getBroadcast(c, requestCode, i, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    private static void setAlarm(AlarmManager am, long at, PendingIntent pi) {
        boolean exact = Build.VERSION.SDK_INT < 31 || am.canScheduleExactAlarms();
        try {
            if (exact) am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi);
            else am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi);
        } catch (SecurityException e) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi);
        }
    }

    /** Shows a "session done" or "goal check" notification (from {@link AlarmReceiver}). */
    static void ring(Context c, Intent i) {
        createChannels(c);
        NotificationManager nm = c.getSystemService(NotificationManager.class);
        nm.cancel(ID_ONGOING);
        Notification n = new Notification.Builder(c, i.getStringExtra("channel"))
                .setSmallIcon(R.drawable.ic_stat_oppo)
                .setColor(0xFFA44A3F)
                .setContentTitle(i.getStringExtra("title"))
                .setContentText(i.getStringExtra("body"))
                .setStyle(new Notification.BigTextStyle().bigText(i.getStringExtra("body")))
                .setCategory(Notification.CATEGORY_ALARM)
                .setAutoCancel(true)
                .setContentIntent(openApp(c))
                .build();
        notifySafely(nm, i.getIntExtra("id", ID_END), n);
        if (i.getIntExtra("id", ID_END) == ID_END) {  // the widget stops counting and says so
            try {
                JSONObject plan = lastPlan(c);
                plan.put("running", false).put("ended", true);
                c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString(KEY_PLAN, plan.toString()).commit();
            } catch (Exception ignored) {
            }
            OppoWidget.refresh(c);
        }
    }

    private static void notifySafely(NotificationManager nm, int id, Notification n) {
        try {
            nm.notify(id, n);
        } catch (SecurityException e) {  // notifications turned off
            android.util.Log.i("PomoOppo", "notifications not allowed");
        }
    }
}
