
package com.nexusai.nexus_ai

import android.app.Notification
import android.content.Context
import android.os.PowerManager
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.speech.tts.TextToSpeech
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject
import java.util.Locale

class NotificationListener : NotificationListenerService() {

    companion object {
        private const val PREFS = "nexus_notifications"
        private const val KEY = "notifications"
        private const val MAX_NOTIFICATIONS = 100
    }

    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var pendingSpeech: String? = null

    override fun onCreate() {
        super.onCreate()

        tts = TextToSpeech(applicationContext) { status ->
            if (status == TextToSpeech.SUCCESS) {
                val languageResult = tts?.setLanguage(Locale("tr", "TR"))
                ttsReady = languageResult != TextToSpeech.LANG_MISSING_DATA &&
                    languageResult != TextToSpeech.LANG_NOT_SUPPORTED

                if (ttsReady) {
                    pendingSpeech?.let { speak(it) }
                    pendingSpeech = null
                }
            } else {
                ttsReady = false
                Log.e("NEXUS_NOTIFICATION", "TTS başlatılamadı")
            }
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return

        try {
            val notification = sbn.notification ?: return

            if (notification.flags and Notification.FLAG_GROUP_SUMMARY != 0) {
                return
            }

            val packageName = sbn.packageName

            // NEXUS AI kendi bildirimlerini kaydetmez veya okumaz.
            if (packageName == applicationContext.packageName) return

            val prefs = getSharedPreferences(PREFS, MODE_PRIVATE)

            // Uygulama filtresi: seçilmeyen uygulamaları tamamen atla.
            val filterConfigured =
                prefs.getBoolean("filter_configured", false)

            if (filterConfigured) {
                val selectedApps =
                    prefs.getStringSet("selected_apps", emptySet()) ?: emptySet()

                if (!selectedApps.contains(packageName)) return
            }

            val extras = notification.extras ?: return

            val title = extras.getCharSequence(
                Notification.EXTRA_TITLE
            )?.toString().orEmpty()

            val text = extras.getCharSequence(
                Notification.EXTRA_BIG_TEXT
            )?.toString()
                ?.takeIf { it.isNotBlank() }
                ?: extras.getCharSequence(
                    Notification.EXTRA_TEXT
                )?.toString().orEmpty()

            if (title.isBlank() && text.isBlank()) return

            val appName = try {
                val appInfo = packageManager.getApplicationInfo(packageName, 0)
                packageManager.getApplicationLabel(appInfo).toString()
            } catch (_: Exception) {
                packageName
            }

            val item = JSONObject().apply {
                put("id", "${packageName}_${sbn.postTime}")
                put("appName", appName)
                put("packageName", packageName)
                put("title", title)
                put("text", text)
                put("timestamp", sbn.postTime)
            }

            val oldArray = try {
                JSONArray(prefs.getString(KEY, "[]"))
            } catch (_: Exception) {
                JSONArray()
            }

            val newArray = JSONArray()
            newArray.put(item)

            val start = (oldArray.length() - MAX_NOTIFICATIONS + 1)
                .coerceAtLeast(0)

            for (i in start until oldArray.length()) {
                newArray.put(oldArray.getJSONObject(i))
            }

            prefs.edit()
                .putString(KEY, newArray.toString())
                .apply()

            // Otomatik sesli okuma.
            if (prefs.getBoolean("auto_read_enabled", false)) {
                val onlyWhenScreenOff =
                    prefs.getBoolean("only_screen_off", true)

                val powerManager =
                    getSystemService(Context.POWER_SERVICE) as PowerManager

                val screenIsOff = !powerManager.isInteractive

                if (!onlyWhenScreenOff || screenIsOff) {
                    val content = listOf(title, text)
                        .filter { it.isNotBlank() }
                        .joinToString(". ")

                    if (content.isNotBlank()) {
                        if (ttsReady) {
                            speak(content)
                        } else {
                            pendingSpeech = content
                        }
                    }
                }
            }

        } catch (e: Exception) {
            Log.e("NEXUS_NOTIFICATION", "Bildirim işlenemedi", e)
        }
    }

    private fun speak(message: String) {
        try {
            if (!ttsReady) {
                pendingSpeech = message
                return
            }

            tts?.speak(
                message,
                TextToSpeech.QUEUE_ADD,
                null,
                "nexus_${System.currentTimeMillis()}"
            )
        } catch (e: Exception) {
            Log.e("NEXUS_NOTIFICATION", "Sesli okuma başarısız", e)
        }
    }

    override fun onDestroy() {
        tts?.stop()
        tts?.shutdown()
        tts = null
        ttsReady = false
        super.onDestroy()
    }
}
