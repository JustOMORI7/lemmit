package com.remmy.app

import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "remmy/downloads",
        ).setMethodCallHandler { call, result ->
            if (call.method != "saveToGallery") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val bytes = call.argument<ByteArray>("bytes")
            val displayName = call.argument<String>("displayName") ?: "remmy-media.jpg"
            val mimeType = call.argument<String>("mimeType") ?: "image/jpeg"
            val relativePath = call.argument<String>("relativePath") ?: "Pictures/remmy"
            if (bytes == null) {
                result.error("BAD_ARGS", "Missing bytes", null)
                return@setMethodCallHandler
            }
            Thread {
                try {
                    val saved = saveToGallery(bytes, displayName, mimeType, relativePath)
                    runOnUiThread { result.success(saved) }
                } catch (e: Exception) {
                    runOnUiThread { result.error("SAVE_FAILED", e.message, null) }
                }
            }.start()
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "remmy/live_notifications",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "startService" -> {
                    val instanceUrl = call.argument<String>("instanceUrl") ?: ""
                    val token = call.argument<String>("token") ?: ""
                    val intervalSeconds = (call.argument<Int>("intervalSeconds") ?: 60)
                        .coerceIn(15, 600)
                    val notifyReplies = call.argument<Boolean>("notifyReplies") ?: true
                    val notifyMentions = call.argument<Boolean>("notifyMentions") ?: true
                    val notifyMessages = call.argument<Boolean>("notifyMessages") ?: true

                    val prefs = getSharedPreferences(
                        RemmyLiveNotificationService.PREFS_NAME,
                        Context.MODE_PRIVATE,
                    )
                    prefs.edit()
                        .putBoolean(RemmyLiveNotificationService.KEY_ENABLED, true)
                        .putString(RemmyLiveNotificationService.KEY_INSTANCE_URL, instanceUrl)
                        .putString(RemmyLiveNotificationService.KEY_TOKEN, token)
                        .putInt(RemmyLiveNotificationService.KEY_INTERVAL_SECONDS, intervalSeconds)
                        .putBoolean(RemmyLiveNotificationService.KEY_NOTIFY_REPLIES, notifyReplies)
                        .putBoolean(RemmyLiveNotificationService.KEY_NOTIFY_MENTIONS, notifyMentions)
                        .putBoolean(RemmyLiveNotificationService.KEY_NOTIFY_MESSAGES, notifyMessages)
                        .apply()

                    val intent = Intent(this, RemmyLiveNotificationService::class.java)
                    ContextCompat.startForegroundService(this, intent)
                    result.success(true)
                }
                "stopService" -> {
                    val prefs = getSharedPreferences(
                        RemmyLiveNotificationService.PREFS_NAME,
                        Context.MODE_PRIVATE,
                    )
                    prefs.edit()
                        .putBoolean(RemmyLiveNotificationService.KEY_ENABLED, false)
                        .apply()
                    stopService(Intent(this, RemmyLiveNotificationService::class.java))
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun saveToGallery(
        bytes: ByteArray,
        displayName: String,
        mimeType: String,
        relativePath: String,
    ): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, displayName)
                put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                put(MediaStore.MediaColumns.RELATIVE_PATH, relativePath)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
            val collection = when {
                mimeType.startsWith("image/") -> MediaStore.Images.Media.EXTERNAL_CONTENT_URI
                mimeType.startsWith("video/") -> MediaStore.Video.Media.EXTERNAL_CONTENT_URI
                else -> MediaStore.Files.getContentUri("external")
            }
            val uri = contentResolver.insert(collection, values)
                ?: throw IOException("Could not create media entry")
            contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
                ?: throw IOException("Could not open media output")
            values.clear()
            values.put(MediaStore.MediaColumns.IS_PENDING, 0)
            contentResolver.update(uri, values, null, null)
            return uri.toString()
        }
        // Android 9 and below: write to the public folder directly.
        val typeDir = if (mimeType.startsWith("video/")) {
            Environment.DIRECTORY_MOVIES
        } else {
            Environment.DIRECTORY_PICTURES
        }
        val folder = relativePath.substringAfter("/", "remmy")
        val dir = File(Environment.getExternalStoragePublicDirectory(typeDir), folder)
        dir.mkdirs()
        val file = File(dir, displayName)
        file.writeBytes(bytes)
        return file.absolutePath
    }
}
