package com.rubix.vault.rubix

import android.app.Activity
import android.app.RecoverableSecurityException
import android.content.IntentSender
import android.net.Uri
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.rubix.vault/media"
    private var pendingIntentSender: IntentSender? = null
    private val DELETE_REQUEST_CODE = 1001

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "deleteFromGallery") {
                val pathOrUri = call.argument<String>("path")
                if (pathOrUri != null) {
                    try {
                        val deleted = deleteMediaFile(pathOrUri)
                        if (pendingIntentSender != null) {
                            try {
                                startIntentSenderForResult(pendingIntentSender, DELETE_REQUEST_CODE, null, 0, 0, 0)
                                pendingIntentSender = null
                                result.success(true)
                            } catch (e: IntentSender.SendIntentException) {
                                result.error("INTENT_FAILED", e.message, null)
                            }
                        } else {
                            result.success(deleted)
                        }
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
                try {
                    val rows = contentResolver.delete(uri, null, null)
                    deleted = rows > 0
                } catch (securityEx: SecurityException) {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && securityEx is RecoverableSecurityException) {
                        pendingIntentSender = securityEx.userAction.actionIntent.intentSender
                    } else {
                        securityEx.printStackTrace()
                    }
                }
            } else {
                val file = File(pathOrUri)
                if (file.exists()) {
                    deleted = file.delete()
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
        return deleted
    }
}
