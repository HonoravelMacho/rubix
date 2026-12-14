package com.rubix.vault.rubix

import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.rubix.vault/media"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "deleteFromGallery") {
                val pathOrUri = call.argument<String>("path")
                if (pathOrUri != null) {
                    try {
                        val deleted = deleteMediaFile(pathOrUri)
                        result.success(deleted)
                    } catch (e: Exception) {
                        result.error("DELETE_FAILED", e.message, null)
                    }
                } else {
                    result.error("INVALID_ARGUMENT", "Path is null", null)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    private fun deleteMediaFile(pathOrUri: String): Boolean {
        var deleted = false
        try {
            if (pathOrUri.startsWith("content://")) {
                val uri = Uri.parse(pathOrUri)
                val rows = contentResolver.delete(uri, null, null)
                deleted = rows > 0
            }
            val file = File(pathOrUri)
            if (file.exists()) {
                if (file.delete()) {
                    deleted = true
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
        return deleted
    }
}
