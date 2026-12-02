package com.madhavp.utilzhub

import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Typeface
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.utilzhub/shortcuts"
    private var channel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "shareText" -> {
                    val text = call.argument<String>("text") ?: ""
                    val subject = call.argument<String>("subject") ?: ""
                    try {
                        val send = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_TEXT, text)
                            if (subject.isNotEmpty()) putExtra(Intent.EXTRA_SUBJECT, subject)
                        }
                        startActivity(Intent.createChooser(send, null))
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                "isSupported" -> {
                    result.success(ShortcutManagerCompat.isRequestPinShortcutSupported(this))
                }
                "getInitialToolId" -> {
                    val toolId = intent?.getStringExtra(EXTRA_TOOL_ID)
                    // Consume it so a rotation / re-attach doesn't reopen the tool.
                    intent?.removeExtra(EXTRA_TOOL_ID)
                    result.success(toolId ?: "")
                }
                "pinShortcut" -> {
                    val id = call.argument<String>("id") ?: ""
                    val label = call.argument<String>("label") ?: "Tool"
                    if (id.isEmpty()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    try {
                        val launch = Intent(this, MainActivity::class.java).apply {
                            action = Intent.ACTION_VIEW
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                            putExtra(EXTRA_TOOL_ID, id)
                        }
                        val shortcut = ShortcutInfoCompat.Builder(this, "tool_$id")
                            .setShortLabel(label.take(24))
                            .setLongLabel(label)
                            .setIcon(IconCompat.createWithBitmap(createLetterBitmap(label)))
                            .setIntent(launch)
                            .build()
                        result.success(ShortcutManagerCompat.requestPinShortcut(this, shortcut, null))
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Shortcut tapped while the app is already running (singleTop). */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val toolId = intent.getStringExtra(EXTRA_TOOL_ID)
        if (!toolId.isNullOrEmpty()) {
            channel?.invokeMethod("openTool", toolId)
        }
    }

    /** Creates a 96×96 bitmap with the first letter of the tool name. */
    private fun createLetterBitmap(label: String): Bitmap {
        val size = 96
        val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        val bgPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = 0xFF4F46E5.toInt()
            style = Paint.Style.FILL
        }
        canvas.drawCircle(size / 2f, size / 2f, size / 2f, bgPaint)
        val textPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = 0xFFFFFFFF.toInt()
            textSize = 48f
            typeface = Typeface.DEFAULT_BOLD
            textAlign = Paint.Align.CENTER
        }
        val letter = label.firstOrNull()?.uppercase() ?: "U"
        val yPos = size / 2f - (textPaint.descent() + textPaint.ascent()) / 2f
        canvas.drawText(letter, size / 2f, yPos, textPaint)
        return bmp
    }

    companion object {
        private const val EXTRA_TOOL_ID = "tool_id"
    }
}
