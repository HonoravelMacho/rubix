package com.rubix.vault.rubix

import android.app.Activity
import android.app.RecoverableSecurityException
import android.content.ContentUris
import android.content.IntentSender
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.rubix.vault/media"
    private val DELETE_REQUEST_CODE = 1001

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "deleteFromGallery") {
                val pathOrUri = call.argument<String>("path")
                val fileName = call.argument<String>("fileName")
                val isVideo = call.argument<Boolean>("isVideo") ?: false

                try {
                    val deleted = deleteMedia(pathOrUri, fileName, isVideo)
                    result.success(deleted)
                } catch (e: Exception) {
                    result.error("DELETE_FAILED", e.message, null)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    private fun deleteMedia(pathOrUri: String?, fileName: String?, isVideo: Boolean): Boolean {
        var success = false

        // 1. Try finding by original filename in MediaStore
        if (fileName != null) {
            val mediaUri = findMediaUriByName(fileName, isVideo)
            if (mediaUri != null) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    try {
                        val pendingIntent = MediaStore.createDeleteRequest(contentResolver, listOf(mediaUri))
                        startIntentSenderForResult(pendingIntent.intentSender, DELETE_REQUEST_CODE, null, 0, 0, 0)
                        return true
                    } catch (e: Exception) {
                        e.printStackTrace()
                    }
                } else {
                    try {
                        val rows = contentResolver.delete(mediaUri, null, null)
                        if (rows > 0) return true
                    } catch (securityEx: SecurityException) {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && securityEx is RecoverableSecurityException) {
                            try {
                                startIntentSenderForResult(securityEx.userAction.actionIntent.intentSender, DELETE_REQUEST_CODE, null, 0, 0, 0)
                                return true
                            } catch (e: Exception) {
                                e.printStackTrace()
                            }
                        }
                    } catch (e: Exception) {
                        e.printStackTrace()
                    }
                }
            }
        }

        // 2. Try direct content URI / file path deletion
        if (pathOrUri != null) {
            try {
                if (pathOrUri.startsWith("content://")) {
                    val uri = Uri.parse(pathOrUri)
                    val rows = contentResolver.delete(uri, null, null)
                    success = rows > 0
                } else {
                    val file = File(pathOrUri)
                    if (file.exists()) {
                        success = file.delete()
                    }
                }
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }

        return success
    }

    private fun findMediaUriByName(fileName: String, isVideo: Boolean): Uri? {
        try {
            val collection = if (isVideo) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    MediaStore.Video.Media.getContentUri(MediaStore.VOLUME_EXTERNAL)
                } else {
                    MediaStore.Video.Media.EXTERNAL_CONTENT_URI
                }
            } else {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL)
                } else {
                    MediaStore.Images.Media.EXTERNAL_CONTENT_URI
                }
            }

            val projection = arrayOf(MediaStore.MediaColumns._ID, MediaStore.MediaColumns.DISPLAY_NAME)
            val selection = "${MediaStore.MediaColumns.DISPLAY_NAME} = ?"
            val selectionArgs = arrayOf(fileName)

            contentResolver.query(collection, projection, selection, selectionArgs, null)?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val idColumn = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns._ID)
                    val id = cursor.getLong(idColumn)
                    return ContentUris.withAppendedId(collection, id)
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
        return null
    }
}
