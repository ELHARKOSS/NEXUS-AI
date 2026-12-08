
package com.nexusai.nexus_ai

import android.app.ActivityManager
import android.app.AppOpsManager
import android.app.usage.UsageStatsManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.BatteryManager
import android.os.Build
import android.os.Environment
import android.os.Process
import android.os.StatFs
import android.provider.Settings
import org.json.JSONArray
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val CHANNEL = "nexus/device"
    private val PREFS = "nexus_notifications"

    // ---------------------------------------------------------
    // YÜKLÜ UYGULAMALARI GETİR
    // ---------------------------------------------------------

    @Suppress("DEPRECATION")
    private fun getInstalledApps(): List<Map<String, String>> {
        val intent = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }

        val activities =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.queryIntentActivities(
                    intent,
                    PackageManager.ResolveInfoFlags.of(0)
                )
            } else {
                packageManager.queryIntentActivities(intent, 0)
            }

        return activities.mapNotNull { info ->
            val appName = info.loadLabel(packageManager).toString()
            val packageName = info.activityInfo.packageName
            val activityName = info.activityInfo.name

            if (
                appName.isBlank() ||
                packageName.isBlank() ||
                activityName.isBlank()
            ) {
                null
            } else {
                mapOf(
                    "name" to appName,
                    "packageName" to packageName,
                    "activityName" to activityName
                )
            }
        }
            .distinctBy { it["packageName"] }
            .sortedBy { it["name"]?.lowercase() }
    }

    // ---------------------------------------------------------
    // BİLDİRİM ERİŞİMİ
    // ---------------------------------------------------------

    private fun hasNotificationAccess(): Boolean {
        val enabled = Settings.Secure.getString(
            contentResolver,
            "enabled_notification_listeners"
        ) ?: return false

        val component = ComponentName(
            this,
            NotificationListener::class.java
        )

        return enabled.contains(component.flattenToString())
    }

    // ---------------------------------------------------------
    // KAYDEDİLEN BİLDİRİMLER
    // ---------------------------------------------------------

    private fun getSavedNotifications(): List<Map<String, Any>> {
        val prefs = getSharedPreferences(PREFS, MODE_PRIVATE)
        val json = prefs.getString("notifications", "[]") ?: "[]"
        val array = JSONArray(json)

        val result = mutableListOf<Map<String, Any>>()

        for (i in 0 until array.length()) {
            val item = array.getJSONObject(i)

            result.add(
                mapOf(
                    "id" to item.optString("id"),
                    "appName" to item.optString("appName"),
                    "packageName" to item.optString("packageName"),
                    "title" to item.optString("title"),
                    "text" to item.optString("text"),
                    "timestamp" to item.optLong("timestamp")
                )
            )
        }

        return result.reversed()
    }

    // ---------------------------------------------------------
    // BİLDİRİM AYARLARI
    // ---------------------------------------------------------

    private fun getNotificationSettings(): Map<String, Any> {
        val prefs = getSharedPreferences(PREFS, MODE_PRIVATE)

        return mapOf(
            "selectedApps" to
                (
                    prefs.getStringSet(
                        "selected_apps",
                        emptySet()
                    ) ?: emptySet()
                ).toList(),

            "filterConfigured" to
                prefs.getBoolean("filter_configured", false),

            "autoReadEnabled" to
                prefs.getBoolean("auto_read_enabled", false),

            "onlyWhenScreenOff" to
                prefs.getBoolean("only_screen_off", true)
        )
    }

    // ---------------------------------------------------------
    // UYGULAMA KULLANIM İZNİ KONTROLÜ
    // ---------------------------------------------------------

    @Suppress("DEPRECATION")
    private fun hasUsageAccess(): Boolean {
        val appOps =
            getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager

        val mode = appOps.checkOpNoThrow(
            AppOpsManager.OPSTR_GET_USAGE_STATS,
            Process.myUid(),
            packageName
        )

        return mode == AppOpsManager.MODE_ALLOWED
    }

    // ---------------------------------------------------------
    // TELEFON BİLGİLERİ: PİL, RAM, DEPOLAMA
    // ---------------------------------------------------------

    private fun getDeviceInfo(): Map<String, Any> {

        // Pil bilgisi
        val batteryIntent = registerReceiver(
            null,
            IntentFilter(Intent.ACTION_BATTERY_CHANGED)
        )

        val level = batteryIntent?.getIntExtra(
            BatteryManager.EXTRA_LEVEL,
            -1
        ) ?: -1

        val scale = batteryIntent?.getIntExtra(
            BatteryManager.EXTRA_SCALE,
            -1
        ) ?: -1

        val batteryPercent =
            if (level >= 0 && scale > 0) {
                (level * 100) / scale
            } else {
                -1
            }

        val batteryStatus = batteryIntent?.getIntExtra(
            BatteryManager.EXTRA_STATUS,
            BatteryManager.BATTERY_STATUS_UNKNOWN
        ) ?: BatteryManager.BATTERY_STATUS_UNKNOWN

        val charging =
            batteryStatus == BatteryManager.BATTERY_STATUS_CHARGING ||
            batteryStatus == BatteryManager.BATTERY_STATUS_FULL

        // RAM bilgisi
        val activityManager =
            getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager

        val memoryInfo = ActivityManager.MemoryInfo()
        activityManager.getMemoryInfo(memoryInfo)

        val totalRam = memoryInfo.totalMem
        val availableRam = memoryInfo.availMem
        val usedRam = totalRam - availableRam

        // Depolama bilgisi
        val stat = StatFs(Environment.getDataDirectory().path)

        val totalStorage = stat.totalBytes
        val freeStorage = stat.availableBytes
        val usedStorage = totalStorage - freeStorage

        return mapOf(
            // Pil
            "batteryPercent" to batteryPercent,
            "batteryLevel" to batteryPercent,
            "charging" to charging,
            "isCharging" to charging,

            // RAM
            "totalRam" to totalRam,
            "usedRam" to usedRam,
            "availableRam" to availableRam,
            "freeRam" to availableRam,

            // Depolama
            "totalStorage" to totalStorage,
            "usedStorage" to usedStorage,
            "freeStorage" to freeStorage
        )
    }

    // ---------------------------------------------------------
    // EN ÇOK KULLANILAN UYGULAMALAR
    // ---------------------------------------------------------

    private fun getAppUsage(): List<Map<String, Any>> {
        if (!hasUsageAccess()) {
            return emptyList()
        }

        val usageManager =
            getSystemService(Context.USAGE_STATS_SERVICE)
                as UsageStatsManager

        val endTime = System.currentTimeMillis()
        val startTime =
            endTime - 24L * 60L * 60L * 1000L

        val stats = usageManager.queryAndAggregateUsageStats(
            startTime,
            endTime
        )

        return stats.values
            .filter {
                it.totalTimeInForeground > 0 &&
                    it.packageName != packageName
            }
            .sortedByDescending {
                it.totalTimeInForeground
            }
            .take(15)
            .map { stat ->

                val appName = try {
                    val appInfo = packageManager.getApplicationInfo(
                        stat.packageName,
                        0
                    )

                    packageManager.getApplicationLabel(
                        appInfo
                    ).toString()

                } catch (_: Exception) {
                    stat.packageName
                }

                mapOf(
                    "appName" to appName,
                    "name" to appName,
                    "packageName" to stat.packageName,
                    "usageMillis" to stat.totalTimeInForeground,
                    "totalTimeInForeground" to
                        stat.totalTimeInForeground
                )
            }
    }

    // ---------------------------------------------------------
    // CİHAZ AYARLARINI AÇ
    // ---------------------------------------------------------

    private fun openDeviceSettings(type: String): Boolean {

        val action = when (type) {
            "wifi" -> Settings.ACTION_WIFI_SETTINGS
            "bluetooth" -> Settings.ACTION_BLUETOOTH_SETTINGS
            "sound" -> Settings.ACTION_SOUND_SETTINGS
            "display" -> Settings.ACTION_DISPLAY_SETTINGS
            "general" -> Settings.ACTION_SETTINGS
            else -> return false
        }

        return try {
            startActivity(Intent(action))
            true
        } catch (_: Exception) {
            false
        }
    }

    // ---------------------------------------------------------
    // FLUTTER METHOD CHANNEL
    // ---------------------------------------------------------

    override fun configureFlutterEngine(
        flutterEngine: FlutterEngine
    ) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->

            when (call.method) {

                // Yüklü uygulamaları getir
                "getInstalledApps" -> {
                    try {
                        result.success(getInstalledApps())
                    } catch (e: Exception) {
                        result.error(
                            "APP_LIST_ERROR",
                            e.message,
                            null
                        )
                    }
                }

                // Uygulama aç
                "openApp" -> {
                    val packageName =
                        call.argument<String>("packageName")

                    val activityName =
                        call.argument<String>("activityName")

                    if (packageName.isNullOrBlank()) {
                        result.success(false)
                    } else {
                        try {
                            var launchIntent =
                                packageManager.getLaunchIntentForPackage(
                                    packageName
                                )

                            if (
                                launchIntent == null &&
                                !activityName.isNullOrBlank()
                            ) {
                                launchIntent = Intent().apply {
                                    component = ComponentName(
                                        packageName,
                                        activityName
                                    )
                                }
                            }

                            if (launchIntent != null) {
                                launchIntent.addFlags(
                                    Intent.FLAG_ACTIVITY_NEW_TASK
                                )

                                startActivity(launchIntent)
                                result.success(true)
                            } else {
                                result.success(false)
                            }

                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                }

                // Bildirim erişim ayarlarını aç
                "openNotificationAccessSettings" -> {
                    try {
                        startActivity(
                            Intent(
                                Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS
                            )
                        )

                        result.success(true)

                    } catch (_: Exception) {
                        result.success(false)
                    }
                }

                // Bildirim izni kontrolü
                "hasNotificationAccess" -> {
                    result.success(hasNotificationAccess())
                }

                // Bildirimleri getir
                "getNotifications" -> {
                    try {
                        result.success(getSavedNotifications())
                    } catch (e: Exception) {
                        result.error(
                            "NOTIFICATION_ERROR",
                            e.message,
                            null
                        )
                    }
                }

                // Bildirimleri temizle
                "clearNotifications" -> {
                    getSharedPreferences(
                        PREFS,
                        MODE_PRIVATE
                    )
                        .edit()
                        .remove("notifications")
                        .apply()

                    result.success(true)
                }

                // Bildirim ayarlarını getir
                "getNotificationSettings" -> {
                    result.success(getNotificationSettings())
                }

                // Bildirim ayarlarını kaydet
                "setNotificationSettings" -> {
                    try {
                        val selectedApps =
                            call.argument<List<String>>(
                                "selectedApps"
                            ) ?: emptyList()

                        val filterConfigured =
                            call.argument<Boolean>(
                                "filterConfigured"
                            ) ?: true

                        val autoReadEnabled =
                            call.argument<Boolean>(
                                "autoReadEnabled"
                            ) ?: false

                        val onlyWhenScreenOff =
                            call.argument<Boolean>(
                                "onlyWhenScreenOff"
                            ) ?: true

                        getSharedPreferences(
                            PREFS,
                            MODE_PRIVATE
                        )
                            .edit()
                            .putStringSet(
                                "selected_apps",
                                selectedApps.toSet()
                            )
                            .putBoolean(
                                "filter_configured",
                                filterConfigured
                            )
                            .putBoolean(
                                "auto_read_enabled",
                                autoReadEnabled
                            )
                            .putBoolean(
                                "only_screen_off",
                                onlyWhenScreenOff
                            )
                            .apply()

                        result.success(true)

                    } catch (e: Exception) {
                        result.error(
                            "SETTINGS_ERROR",
                            e.message,
                            null
                        )
                    }
                }

                // Pil, RAM ve depolama bilgilerini getir
                "getDeviceInfo" -> {
                    try {
                        result.success(getDeviceInfo())
                    } catch (e: Exception) {
                        result.error(
                            "DEVICE_INFO_ERROR",
                            e.message,
                            null
                        )
                    }
                }

                // Kullanım erişimi kontrolü
                "hasUsageAccess" -> {
                    try {
                        result.success(hasUsageAccess())
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }

                // Kullanım erişimi ayarlarını aç
                "openUsageAccessSettings" -> {
                    try {
                        startActivity(
                            Intent(
                                Settings.ACTION_USAGE_ACCESS_SETTINGS
                            )
                        )

                        result.success(true)

                    } catch (_: Exception) {
                        result.success(false)
                    }
                }

                // Uygulama kullanım raporu
                "getAppUsage" -> {
                    try {
                        result.success(getAppUsage())
                    } catch (e: Exception) {
                        result.error(
                            "APP_USAGE_ERROR",
                            e.message,
                            null
                        )
                    }
                }

                // Wi-Fi, Bluetooth, ses ve ekran ayarları
                "openDeviceSettings" -> {
                    val type =
                        call.argument<String>("type") ?: ""

                    result.success(openDeviceSettings(type))
                }

                else -> {
                    result.notImplemented()
                }
            }
        }
    }
}
