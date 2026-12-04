package com.kaselyakbence.workouttracker

import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "workouttracker/app_icon")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "enabled" -> result.success(enabledAlias())
                    "select" -> {
                        val alias = call.arguments as? String
                        if (alias == null || alias !in ALIASES) {
                            result.error("bad_alias", "Unknown alias $alias", null)
                        } else {
                            selectAlias(alias)
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        // REM-7: "Open Android settings" on the Reminders card. No
        // permission is needed to open a settings screen.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "workouttracker/system")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openNotificationSettings" -> {
                        openNotificationSettings()
                        result.success(null)
                    }
                    // TIME-6 (sprint 8): the stopwatch keeps the screen on
                    // while it is open. A window flag needs no permission.
                    "keepScreenOn" -> {
                        if (call.arguments == true) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /// This app's notification settings (Android 8 and later), else its
    /// app info page.
    private fun openNotificationSettings() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                .setData(Uri.fromParts("package", packageName, null))
        }
        try {
            startActivity(intent)
        } catch (e: Exception) {
            startActivity(
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                    .setData(Uri.fromParts("package", packageName, null))
            )
        }
    }

    private fun component(alias: String) = ComponentName(this, "$packageName.$alias")

    /// The launcher alias shown now (ICON-4). An untouched alias follows
    /// the manifest: only the default one is enabled there.
    private fun enabledAlias(): String? = ALIASES.firstOrNull { alias ->
        when (packageManager.getComponentEnabledSetting(component(alias))) {
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED -> true
            PackageManager.COMPONENT_ENABLED_STATE_DEFAULT -> alias == DEFAULT_ALIAS
            else -> false
        }
    }

    /// Enables [alias] first and then disables the others, so there is
    /// never a moment without a launcher entry; DONT_KILL_APP (ICON-4).
    private fun selectAlias(alias: String) {
        val pm = packageManager
        pm.setComponentEnabledSetting(
            component(alias),
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
            PackageManager.DONT_KILL_APP,
        )
        for (other in ALIASES) {
            if (other == alias) continue
            pm.setComponentEnabledSetting(
                component(other),
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                PackageManager.DONT_KILL_APP,
            )
        }
    }

    private companion object {
        /// AppIconRules.aliasFor in lib/domain/app_icon.dart; keep both equal.
        val ALIASES = listOf(
            "LauncherCobalt", "LauncherBlush", "LauncherForest", "LauncherNeon",
        )
        const val DEFAULT_ALIAS = "LauncherCobalt"
    }
}
