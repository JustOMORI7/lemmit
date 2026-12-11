package com.remmy.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.TimeUnit

class RemmyLiveNotificationService : Service() {
    companion object {
        const val PREFS_NAME = "remmy_live_prefs"
        const val KEY_ENABLED = "enabled"
        const val KEY_INSTANCE_URL = "instance_url"
        const val KEY_TOKEN = "token"
        const val KEY_INTERVAL_SECONDS = "interval_seconds"
        const val KEY_NOTIFY_REPLIES = "notify_replies"
        const val KEY_NOTIFY_MENTIONS = "notify_mentions"
        const val KEY_NOTIFY_MESSAGES = "notify_messages"
        const val KEY_LAST_REPLIES = "last_replies"
        const val KEY_LAST_MENTIONS = "last_mentions"
        const val KEY_LAST_MESSAGES = "last_messages"

        private const val ONGOING_CHANNEL_ID = "remmy_live_service"
        private const val UPDATES_CHANNEL_ID = "remmy_updates_v2"
        private const val ONGOING_NOTIFICATION_ID = 9001
    }

    private var scheduler: ScheduledExecutorService? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val enabled = prefs.getBoolean(KEY_ENABLED, false)
        val instanceUrl = prefs.getString(KEY_INSTANCE_URL, "")?.trimEnd('/') ?: ""
        val token = prefs.getString(KEY_TOKEN, "") ?: ""
        val intervalSeconds = prefs.getInt(KEY_INTERVAL_SECONDS, 60).coerceIn(15, 600)

        if (!enabled || instanceUrl.isEmpty() || token.isEmpty()) {
            stopForegroundCompat()
            stopSelf()
            return START_NOT_STICKY
        }

        ensureChannels()
        val ongoing = buildOngoingNotification(intervalSeconds)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                ONGOING_NOTIFICATION_ID,
                ongoing,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
            )
        } else {
            startForeground(ONGOING_NOTIFICATION_ID, ongoing)
        }

        restartScheduler(intervalSeconds)
        return START_STICKY
    }

    override fun onDestroy() {
        scheduler?.shutdownNow()
        scheduler = null
        super.onDestroy()
    }

    private fun stopForegroundCompat() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
    }

    private fun restartScheduler(intervalSeconds: Int) {
        scheduler?.shutdownNow()
        val exec = Executors.newSingleThreadScheduledExecutor()
        scheduler = exec
        exec.scheduleWithFixedDelay(
            {
                try {
                    pollOnce()
                } catch (_: Throwable) {
                    // Keep scheduler alive across transient network errors.
                }
            },
            5L,
            intervalSeconds.toLong(),
            TimeUnit.SECONDS,
        )
    }

    private fun pollOnce() {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        if (!prefs.getBoolean(KEY_ENABLED, false)) return
        val instanceUrl = prefs.getString(KEY_INSTANCE_URL, "")?.trimEnd('/') ?: ""
        val token = prefs.getString(KEY_TOKEN, "") ?: ""
        if (instanceUrl.isEmpty() || token.isEmpty()) return

        val url = URL("$instanceUrl/api/v3/user/unread_count")
        val conn = (url.openConnection() as HttpURLConnection).apply {
            requestMethod = "GET"
            connectTimeout = 15_000
            readTimeout = 15_000
            setRequestProperty("Accept", "application/json")
            setRequestProperty("Authorization", "Bearer $token")
            setRequestProperty("Cookie", "jwt=$token")
        }
        try {
            if (conn.responseCode != 200) return
            val body = conn.inputStream.bufferedReader().use { it.readText() }
            val json = JSONObject(body)
            val replies = json.optInt("replies", 0)
            val mentions = json.optInt("mentions", 0)
            val messages = json.optInt("private_messages", 0)

            val lastReplies = prefs.getInt(KEY_LAST_REPLIES, -1)
            val lastMentions = prefs.getInt(KEY_LAST_MENTIONS, -1)
            val lastMessages = prefs.getInt(KEY_LAST_MESSAGES, -1)

            val notifyReplies = prefs.getBoolean(KEY_NOTIFY_REPLIES, true)
            val notifyMentions = prefs.getBoolean(KEY_NOTIFY_MENTIONS, true)
            val notifyMessages = prefs.getBoolean(KEY_NOTIFY_MESSAGES, true)

            prefs.edit()
                .putInt(KEY_LAST_REPLIES, replies)
                .putInt(KEY_LAST_MENTIONS, mentions)
                .putInt(KEY_LAST_MESSAGES, messages)
                .apply()

            if (lastReplies < 0 || lastMentions < 0 || lastMessages < 0) {
                return
            }

            if (notifyReplies && replies > lastReplies) {
                val delta = replies - lastReplies
                showUpdateNotification(
                    id = 9101,
                    title = if (delta == 1) "New reply" else "$delta new replies",
                    body = "You have $replies unread ${if (replies == 1) "reply" else "replies"}.",
                )
            }
            if (notifyMentions && mentions > lastMentions) {
                val delta = mentions - lastMentions
                showUpdateNotification(
                    id = 9102,
                    title = if (delta == 1) "New mention" else "$delta new mentions",
                    body = "You have $mentions unread ${if (mentions == 1) "mention" else "mentions"}.",
                )
            }
            if (notifyMessages && messages > lastMessages) {
                val delta = messages - lastMessages
                showUpdateNotification(
                    id = 9103,
                    title = if (delta == 1) "New private message" else "$delta new private messages",
                    body = "You have $messages unread private ${if (messages == 1) "message" else "messages"}.",
                )
            }
        } finally {
            conn.disconnect()
        }
    }

    private fun ensureChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (nm.getNotificationChannel(ONGOING_CHANNEL_ID) == null) {
            val ongoing = NotificationChannel(
                ONGOING_CHANNEL_ID,
                "Live background sync",
                NotificationManager.IMPORTANCE_MIN,
            ).apply {
                description = "Keeps live notifications active in the background"
                setShowBadge(false)
            }
            nm.createNotificationChannel(ongoing)
        }
        if (nm.getNotificationChannel(UPDATES_CHANNEL_ID) == null) {
            val updates = NotificationChannel(
                UPDATES_CHANNEL_ID,
                "Updates",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "Replies, mentions and private messages"
            }
            nm.createNotificationChannel(updates)
        }
    }

    private fun buildOngoingNotification(intervalSeconds: Int): Notification {
        val intervalText = if (intervalSeconds < 60) {
            "${intervalSeconds}s"
        } else {
            "${intervalSeconds / 60}m"
        }
        val launchIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val pending = PendingIntent.getActivity(
            this,
            0,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return NotificationCompat.Builder(this, ONGOING_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("remmy live notifications")
            .setContentText("Checking every $intervalText")
            .setOngoing(true)
            .setSilent(true)
            .setPriority(NotificationCompat.PRIORITY_MIN)
            .setContentIntent(pending)
            .build()
    }

    private fun showUpdateNotification(id: Int, title: String, body: String) {
        val launchIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val pending = PendingIntent.getActivity(
            this,
            id,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val notification = NotificationCompat.Builder(this, UPDATES_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setAutoCancel(true)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setContentIntent(pending)
            .build()
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(id, notification)
    }
}
