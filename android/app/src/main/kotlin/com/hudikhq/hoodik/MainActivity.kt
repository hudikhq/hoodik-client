package com.hudikhq.hoodik

import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// `FlutterFragmentActivity` (rather than the default `FlutterActivity`) is
// required by `local_auth_android` — its BiometricPrompt host needs a
// FragmentActivity ancestor. With plain FlutterActivity the plugin throws
// `PlatformException(code: "no_fragment_activity")` on every biometric
// attempt, which the unlock screen surfaces as a generic "Biometric
// failed" (see GitHub issue #160 — Galaxy S25 / Android 16).
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            PLAY_AVAILABILITY_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isPlayAvailable" -> result.success(
                    mapOf(
                        "playStore" to isInstalledAndEnabled(PLAY_STORE_PACKAGE),
                        "playServices" to isInstalledAndEnabled(PLAY_SERVICES_PACKAGE),
                    ),
                )
                else -> result.notImplemented()
            }
        }
    }

    // Installed and not in a disabled state. PackageManager only —
    // GoogleApiAvailability can show its own error dialog when Play is missing.
    private fun isInstalledAndEnabled(packageName: String): Boolean {
        val pm = packageManager
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getPackageInfo(packageName, PackageManager.PackageInfoFlags.of(0))
            } else {
                @Suppress("DEPRECATION")
                pm.getPackageInfo(packageName, 0)
            }
        } catch (e: PackageManager.NameNotFoundException) {
            return false
        }
        val state = try {
            pm.getApplicationEnabledSetting(packageName)
        } catch (e: IllegalArgumentException) {
            return false
        }
        return when (state) {
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED_USER,
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED_UNTIL_USED,
            -> false
            else -> true
        }
    }

    private companion object {
        const val PLAY_AVAILABILITY_CHANNEL = "io.hoodik.app/play_availability"
        const val PLAY_STORE_PACKAGE = "com.android.vending"
        const val PLAY_SERVICES_PACKAGE = "com.google.android.gms"
    }
}
