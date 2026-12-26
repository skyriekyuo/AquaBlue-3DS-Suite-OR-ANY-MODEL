package com.sagact.ubuntuios

import android.annotation.SuppressLint
import android.app.Activity
import android.app.admin.DevicePolicyManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.view.KeyEvent
import android.view.View
import android.view.WindowInsets
import android.view.WindowInsetsController
import android.webkit.JavascriptInterface
import android.webkit.WebChromeClient
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import java.io.File

class MainActivity : Activity() {
    private lateinit var webView: WebView

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        requestSystemPermissions()
        extractAndStartUbuntuCores()

        webView = WebView(this).apply {
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            settings.allowFileAccess = true
            settings.allowUniversalAccessFromFileURLs = true
            settings.cacheMode = WebSettings.LOAD_DEFAULT
            settings.mediaPlaybackRequiresUserGesture = false

            webViewClient = WebViewClient()
            webChromeClient = WebChromeClient()
            addJavascriptInterface(AndroidHardwareBridge(this@MainActivity), "AndroidBridge")
        }

        setContentView(webView)
        enableImmersiveIosMask()
        webView.loadUrl("file:///android_asset/ui/saga_dual_core.html")
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) enableImmersiveIosMask()
    }

    override fun onBackPressed() {
        webView.evaluateJavascript("if(window.handleIosHomeGesture) window.handleIosHomeGesture();", null)
    }

    override fun onKeyLongPress(keyCode: Int, event: KeyEvent?): Boolean {
        if (keyCode == KeyEvent.KEYCODE_POWER || keyCode == KeyEvent.KEYCODE_VOLUME_DOWN) {
            webView.evaluateJavascript("if(window.openPowerMenu) window.openPowerMenu();", null)
            return true
        }
        return super.onKeyLongPress(keyCode, event)
    }

    private fun extractAndStartUbuntuCores() {
        val coreDir = File(filesDir, "saga_cores").apply { mkdirs() }
        listOf("saga_ubuntu_server.py", "angel_daemon_watchdog.sh").forEach { name ->
            try {
                val outFile = File(coreDir, name)
                assets.open("linux/$name").use { input ->
                    outFile.outputStream().use { output -> input.copyTo(output) }
                }
                outFile.setExecutable(true)
            } catch (_: Exception) {}
        }

        val pyPath = File(coreDir, "saga_ubuntu_server.py").absolutePath
        Thread {
            try {
                // Start in native/rooted Ubuntu or local Android Python runtime
                Runtime.getRuntime().exec(arrayOf("sh", "-c", "pgrep -f saga_ubuntu_server.py || python3 $pyPath &"))
            } catch (_: Exception) {}

            try {
                // Also trigger Termux / PRoot Ubuntu if installed
                val intent = Intent("com.termux.RUN_COMMAND").apply {
                    setClassName("com.termux", "com.termux.app.RunCommandService")
                    putExtra("com.termux.RUN_COMMAND_PATH", "/data/data/com.termux/files/usr/bin/python3")
                    putExtra("com.termux.RUN_COMMAND_ARGUMENTS", arrayOf(pyPath))
                    putExtra("com.termux.RUN_COMMAND_BACKGROUND", true)
                }
                startService(intent)
            } catch (_: Exception) {}
        }.start()
    }

    private fun enableImmersiveIosMask() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            window.setDecorFitsSystemWindows(false)
            window.insetsController?.let {
                it.hide(WindowInsets.Type.statusBars() or WindowInsets.Type.navigationBars())
                it.systemBarsBehavior = WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            }
        } else {
            @Suppress("DEPRECATION")
            window.decorView.systemUiVisibility = (
                View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                or View.SYSTEM_UI_FLAG_FULLSCREEN
                or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                or View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                or View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
                or View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
            )
        }
    }

    private fun requestSystemPermissions() {
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        if (!pm.isIgnoringBatteryOptimizations(packageName)) {
            try {
                startActivity(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:$packageName")))
            } catch (_: Exception) {}
        }
        if (!Settings.canDrawOverlays(this)) {
            try {
                startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:$packageName")))
            } catch (_: Exception) {}
        }
    }

    class AndroidHardwareBridge(private val activity: Activity) {
        @JavascriptInterface
        fun lockScreen() {
            val dpm = activity.getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
            try { dpm.lockNow() } catch (_: Exception) {}
        }

        @JavascriptInterface
        fun executePowerAction(action: String) {
            when (action) {
                "shutdown" -> {
                    try { Runtime.getRuntime().exec(arrayOf("su", "-c", "pkill -f proot; reboot -p")) }
                    catch (_: Exception) { activity.finishAffinity() }
                }
                "reboot" -> {
                    try { Runtime.getRuntime().exec(arrayOf("su", "-c", "pkill -f proot; reboot")) }
                    catch (_: Exception) { activity.recreate() }
                }
            }
        }

        @JavascriptInterface
        fun runUbuntuCommand(cmd: String): String {
            return try {
                val proc = Runtime.getRuntime().exec(arrayOf("sh", "-c", cmd))
                val out = proc.inputStream.bufferedReader().readText()
                val err = proc.errorStream.bufferedReader().readText()
                if (out.isNotBlank()) out else err
            } catch (e: Exception) {
                "ERR: ${e.message}"
            }
        }

        @JavascriptInterface
        fun openAndroidSettings(panel: String) {
            val target = when (panel) {
                "wifi" -> Settings.ACTION_WIFI_SETTINGS
                "bluetooth" -> Settings.ACTION_BLUETOOTH_SETTINGS
                "home" -> Settings.ACTION_HOME_SETTINGS
                else -> Settings.ACTION_SETTINGS
            }
            activity.startActivity(Intent(target).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }
}
