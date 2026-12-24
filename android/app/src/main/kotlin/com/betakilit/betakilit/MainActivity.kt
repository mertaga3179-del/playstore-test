package com.betakilit.betakilit

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val EXTERNAL_LINK_CHANNEL = "com.betakilit.betakilit/external_link"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            EXTERNAL_LINK_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "openUrl" -> {
                    val url = call.argument<String>("url")?.trim().orEmpty()
                    result.success(openExternalUrl(url))
                }
                "launchApp" -> {
                    val pkg = call.argument<String>("packageName")?.trim().orEmpty()
                    result.success(launchInstalledApp(pkg))
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun openExternalUrl(url: String): Boolean {
        if (!(url.startsWith("https://") || url.startsWith("market://"))) {
            return false
        }
        return try {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (_: ActivityNotFoundException) {
            false
        } catch (_: Exception) {
            false
        }
    }

    /// QUERY_ALL_PACKAGES izni eklemeden yüklü hedef uygulamayı başlatmayı dener.
    /// Dönüş değerleri: "opened" | "not_visible_or_not_installed" | "error"
    private fun launchInstalledApp(pkg: String): String {
        if (pkg.isEmpty() || pkg.startsWith("com.example.")) {
            return "not_visible_or_not_installed"
        }
        return try {
            val launchIntent = packageManager.getLaunchIntentForPackage(pkg)
            if (launchIntent != null) {
                launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(launchIntent)
                "opened"
            } else {
                "not_visible_or_not_installed"
            }
        } catch (_: ActivityNotFoundException) {
            "not_visible_or_not_installed"
        } catch (_: SecurityException) {
            "not_visible_or_not_installed"
        } catch (_: Exception) {
            "error"
        }
    }
}
