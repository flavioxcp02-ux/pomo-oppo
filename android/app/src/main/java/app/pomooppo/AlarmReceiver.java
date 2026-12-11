package app.pomooppo;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

/** A session ended (or it's goal-check time) while the app was in the background. */
public class AlarmReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        Alarms.ring(context, intent);
    }
}
