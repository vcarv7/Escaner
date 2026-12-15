package com.example.escaner_1

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/// Canal nativo del actualizador:
/// - `getVersionInfo` devuelve versionCode/versionName reales del paquete.
/// - `getAbis` devuelve las ABIs del dispositivo en orden de preferencia
///   (fallback para manifiestos antiguos, sin APK universal).
/// - `installApk` abre el instalador de Android para la APK descargada
///   (vía FileProvider; sin plugins de terceros porque pub.dev no es
///   alcanzable en esta red). Si Android 8.0+ todavía no permite instalar
///   apps desconocidas para SIGA, abre esa pantalla y devuelve false.
class MainActivity : FlutterActivity() {
    private val updaterChannel = "siga/updater"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, updaterChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getVersionInfo" -> result.success(versionInfo())
                    "getAbis" -> result.success(Build.SUPPORTED_ABIS.toList())
                    "installApk" -> installApk(call.argument<String>("path"), result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun versionInfo(): Map<String, Any> {
        val info = packageManager.getPackageInfo(packageName, 0)
        val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            info.versionCode.toLong()
        }
        return mapOf(
            "versionCode" to versionCode,
            "versionName" to (info.versionName ?: ""),
        )
    }

    private fun installApk(path: String?, result: MethodChannel.Result) {
        if (path.isNullOrBlank()) {
            result.error("bad_args", "Falta la ruta del APK", null)
            return
        }
        try {
            // Android 8.0+ exige permiso por app para instalar apps
            // desconocidas. Si falta, se abre el ajuste y la UI explica que
            // hay que concederlo y volver a pulsar Instalar.
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                !packageManager.canRequestPackageInstalls()
            ) {
                openUnknownSourcesSettings()
                result.success(false)
                return
            }
            val uri: Uri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                File(path),
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            result.success(true)
        } catch (e: Exception) {
            result.error("install_failed", e.message, null)
        }
    }

    /// Abre la pantalla «Instalar apps desconocidas» de SIGA. Algunos
    /// fabricantes no exponen ese intent: se cae a la ficha de la app.
    private fun openUnknownSourcesSettings() {
        val packageUri = Uri.parse("package:$packageName")
        try {
            startActivity(
                Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, packageUri)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            )
        } catch (e: Exception) {
            startActivity(
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, packageUri)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            )
        }
    }
}
