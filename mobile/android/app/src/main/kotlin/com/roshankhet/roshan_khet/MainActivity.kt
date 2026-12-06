package com.roshankhet.roshan_khet

import io.flutter.embedding.android.FlutterActivity
import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                "roshan_khet_updates", "Roshan Khet updates", NotificationManager.IMPORTANCE_HIGH
            )
            channel.description = "Order updates and subscribed Roshan Khet alerts"
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
    }
}
