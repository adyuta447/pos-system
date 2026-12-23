package com.possystem.pos_kasir

import android.content.ActivityNotFoundException
import android.content.Intent
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pos_kasir/whatsapp")
            .setMethodCallHandler { call, result ->
                if (call.method != "sendImage") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                result.success(
                    sendImage(
                        call.argument<String>("phone"),
                        call.argument<String>("text") ?: "",
                        call.argument<String>("path"),
                    ),
                )
            }
    }

    /**
     * Buka chat WhatsApp [phone] (628...) dengan gambar [path] dan [text] sebagai keterangan.
     * link wa.me tidak bisa membawa gambar; WhatsApp menerima nomor tujuan lewat extra "jid".
     * false bila WhatsApp tidak terpasang atau file tidak ada.
     */
    private fun sendImage(phone: String?, text: String, path: String?): Boolean {
        if (phone == null || path == null) return false
        val file = File(path)
        if (!file.exists()) return false
        val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
        val mime = if (path.endsWith(".png", ignoreCase = true)) "image/png" else "image/jpeg"
        // WhatsApp biasa, lalu WhatsApp Business.
        for (pkg in listOf("com.whatsapp", "com.whatsapp.w4b")) {
            val intent = Intent(Intent.ACTION_SEND).apply {
                type = mime
                putExtra(Intent.EXTRA_STREAM, uri)
                putExtra(Intent.EXTRA_TEXT, text)
                putExtra("jid", "$phone@s.whatsapp.net")
                setPackage(pkg)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            try {
                startActivity(intent)
                return true
            } catch (_: ActivityNotFoundException) {
            }
        }
        return false
    }
}
