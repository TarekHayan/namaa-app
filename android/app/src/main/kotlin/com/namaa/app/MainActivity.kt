package com.namaa.app

import android.content.ComponentName
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val icons =
        listOf("original", "green", "blue", "turquoise", "sunset", "burgundy", "sand")

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        useFastestScreen()
    }

    /** Some phones keep an app at 60 Hz until it asks for more. */
    private fun useFastestScreen() {
        val screen =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) display
            else @Suppress("DEPRECATION") windowManager.defaultDisplay
        val now = screen?.mode ?: return
        val fastest =
            screen.supportedModes
                .filter {
                    it.physicalWidth == now.physicalWidth && it.physicalHeight == now.physicalHeight
                }
                .maxByOrNull { it.refreshRate } ?: return
        window.attributes = window.attributes.apply { preferredDisplayModeId = fastest.modeId }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "namaa/app_icon")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "get" -> result.success(currentIcon())
                    "set" -> {
                        val icon = call.arguments as? String
                        if (icon in icons) {
                            setIcon(icon!!)
                            result.success(null)
                        } else {
                            result.error("unknown_icon", "No icon named $icon", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun alias(icon: String) =
        ComponentName(this, "com.namaa.app.Icon" + icon.replaceFirstChar { it.uppercase() })

    private fun currentIcon() =
        icons.drop(1).firstOrNull {
            packageManager.getComponentEnabledSetting(alias(it)) ==
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED
        } ?: "original"

    /** Enables the chosen launcher entry first, so one is always there. */
    private fun setIcon(icon: String) {
        for (name in listOf(icon) + (icons - icon)) {
            packageManager.setComponentEnabledSetting(
                alias(name),
                if (name == icon) PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                else PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                PackageManager.DONT_KILL_APP,
            )
        }
    }
}
