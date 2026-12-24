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
                "openPlayStoreListing" -> {
                    val pkg = call.argument<String>("packageName")?.trim().orEmpty()
                    result.success(openPlayStoreForPackage(pkg))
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

    /// Doğrudan Play Store uygulamasında ilgili paket sayfasını açar (`market://details?id=...`);
    /// Play Store yüklü değilse HTTPS Play Store bağlantısına düşer.
    private fun openPlayStoreForPackage(pkg: String): Boolean {
        if (pkg.isEmpty() || pkg.startsWith("com.example.")) {
            return false
        }
        try {
            val marketIntent = Intent(
                Intent.ACTION_VIEW,
                Uri.parse("market://details?id=$pkg"),
            ).apply {
                setPackage("com.android.vending")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(marketIntent)
            return true
        } catch (_: ActivityNotFoundException) {
            // Play Store uygulaması yoksa web sayfasına düş.
        } catch (_: SecurityException) {
            // Güvenlik kısıtı varsa web sayfasına düş.
        } catch (_: Exception) {
            // Beklenmeyen hata durumunda web sayfasına düş.
        }
        return openExternalUrl("https://play.google.com/store/apps/details?id=$pkg")
    }

    /// QUERY_ALL_PACKAGES izni EKLEMEDEN doğrudan launcher intent ile uygulamayı açmayı dener.
    /// Kurulu değilse veya Android 11+ görünürlük kısıtı fırlatırsa Play Store sayfasına düşer.
    /// Dönüş değerleri: "opened" | "opened_store" | "not_visible_or_not_installed" | "error"
    private fun launchInstalledApp(pkg: String): String {
        if (pkg.isEmpty() || pkg.startsWith("com.example.")) {
            return "not_visible_or_not_installed"
        }
        try {
            val directIntent = Intent(Intent.ACTION_MAIN).apply {
                addCategory(Intent.CATEGORY_LAUNCHER)
                setPackage(pkg)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(directIntent)
            return "opened"
        } catch (_: ActivityNotFoundException) {
            return if (openPlayStoreForPackage(pkg)) "opened_store" else "not_visible_or_not_installed"
        } catch (_: SecurityException) {
            return if (openPlayStoreForPackage(pkg)) "opened_store" else "not_visible_or_not_installed"
        } catch (_: Exception) {
            return if (openPlayStoreForPackage(pkg)) "opened_store" else "error"
        }
    }
}
