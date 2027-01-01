package ke.co.volt254.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Push notifications arrive on this channel (the server names it, and the manifest makes it
        // the default). Making it again is harmless: Android keeps the shopper's own settings for it.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                "volt254_default",
                "News and orders",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply { description = "New drops, offers and updates on your orders" }
            getSystemService(NotificationManager::class.java)?.createNotificationChannel(channel)
        }
    }
}
