package com.lamhah.academy.lite

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage

class LamhahFirebaseMessagingService : FirebaseMessagingService() {

    companion object {
        const val CHANNEL_ID = "lamhah_alerts_v2"
        const val PREFS_NAME = "lamhah_lite_v6"
        const val KEY_FCM_TOKEN = "fcm_token"
        const val KEY_IS_LOGGED_IN = "is_logged_in"

        fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val mgr = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                if (mgr.getNotificationChannel(CHANNEL_ID) == null) {
                    val soundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                    val audioAttrs = AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                    val ch = NotificationChannel(
                        CHANNEL_ID,
                        "إشعارات أكاديمية لمحة",
                        NotificationManager.IMPORTANCE_HIGH
                    ).apply {
                        description = "إشعارات الدورات، المدفوعات، البث المباشر، والإدارة"
                        enableVibration(true)
                        enableLights(true)
                        setSound(soundUri, audioAttrs)
                    }
                    mgr.createNotificationChannel(ch)
                }
            }
        }

        fun showSystemNotification(context: Context, title: String, body: String, notifId: Int? = null) {
            ensureChannel(context)

            val intent = Intent(context, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            }
            val piFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            val pendingIntent = PendingIntent.getActivity(context, 0, intent, piFlags)

            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                android.app.Notification.Builder(context, CHANNEL_ID)
            } else {
                @Suppress("DEPRECATION")
                android.app.Notification.Builder(context)
                    .setDefaults(android.app.Notification.DEFAULT_ALL)
                    .setPriority(android.app.Notification.PRIORITY_HIGH)
            }

            val notif = builder
                .setSmallIcon(R.drawable.ic_notification)
                .setColor(0xFF123B70.toInt())
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(android.app.Notification.BigTextStyle().bigText(body))
                .setAutoCancel(true)
                .setContentIntent(pendingIntent)
                .build()

            val mgr = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            mgr.notify(notifId ?: (System.currentTimeMillis() % 100000).toInt(), notif)
        }
    }

    override fun onNewToken(token: String) {
        super.onNewToken(token)
        getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit().putString(KEY_FCM_TOKEN, token).apply()
    }

    override fun onMessageReceived(message: RemoteMessage) {
        super.onMessageReceived(message)
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val isLoggedIn = prefs.getBoolean(KEY_IS_LOGGED_IN, false)
        // Strict privacy rule: never show external push alerts while logged out.
        if (!isLoggedIn) return

        val title = message.notification?.title ?: message.data["title"] ?: "أكاديمية لمحة"
        val body = message.notification?.body ?: message.data["body"] ?: ""
        showSystemNotification(this, title, body)
    }
}
