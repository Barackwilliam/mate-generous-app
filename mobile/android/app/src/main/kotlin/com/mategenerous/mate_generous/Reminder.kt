package com.mategenerous.mate_generous

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import java.util.Calendar

/**
 * The nightly "Kesha la Usiku" reminder, without any plugin.
 *
 * Dart saves the time and the words (in the user's language) through the
 * "kesha/reminder" channel. One inexact alarm is set for the next evening;
 * when it fires, the notification is shown and the following night's alarm
 * is set. After a reboot or an app update the alarm is set again.
 */
object Reminder {
    private const val PREFS = "kesha_reminder"
    private const val CHANNEL_ID = "kesha_reminder"
    const val ACTION_FIRE = "com.mategenerous.mate_generous.REMINDER"
    private const val NOTIFICATION_ID = 1907

    private fun prefs(c: Context) = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun save(c: Context, enabled: Boolean, hour: Int, minute: Int, title: String, bodies: List<String>, channelName: String) {
        prefs(c).edit()
            .putBoolean("enabled", enabled)
            .putInt("hour", hour)
            .putInt("minute", minute)
            .putString("title", title)
            .putString("bodies", bodies.joinToString("\n"))
            .putString("channel", channelName)
            .apply()
    }

    private fun alarmIntent(c: Context): PendingIntent =
        PendingIntent.getBroadcast(
            c, 7,
            Intent(c, ReminderReceiver::class.java).setAction(ACTION_FIRE),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

    fun schedule(c: Context) {
        val p = prefs(c)
        val alarms = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pending = alarmIntent(c)
        alarms.cancel(pending)
        if (!p.getBoolean("enabled", false)) return
        val next = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, p.getInt("hour", 21))
            set(Calendar.MINUTE, p.getInt("minute", 0))
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (timeInMillis <= System.currentTimeMillis() + 60_000) add(Calendar.DAY_OF_YEAR, 1)
        }
        // Inexact on purpose: no special alarm permission, kind to the battery.
        alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next.timeInMillis, pending)
    }

    fun show(c: Context) {
        val p = prefs(c)
        val manager = c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val name = p.getString("channel", null) ?: "Kesha la Usiku"
            manager.createNotificationChannel(NotificationChannel(CHANNEL_ID, name, NotificationManager.IMPORTANCE_DEFAULT))
        }
        val bodies = (p.getString("bodies", null) ?: "").split("\n").filter { it.isNotBlank() }
        val body = if (bodies.isEmpty()) "" else bodies[Calendar.getInstance().get(Calendar.DAY_OF_YEAR) % bodies.size]
        val open = c.packageManager.getLaunchIntentForPackage(c.packageName)?.apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        } ?: return
        val tap = PendingIntent.getActivity(c, 8, open, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(c, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(c)
        }
        val notification = builder
            .setSmallIcon(R.drawable.ic_stat_reminder)
            .setColor(0xFFFFC23D.toInt())
            .setContentTitle(p.getString("title", null) ?: "Kesha la Usiku")
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setContentIntent(tap)
            .setAutoCancel(true)
            .build()
        manager.notify(NOTIFICATION_ID, notification)
    }
}

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Reminder.ACTION_FIRE) Reminder.show(context)
        // Fired, rebooted, updated or clock changed: set the next evening.
        Reminder.schedule(context)
    }
}
