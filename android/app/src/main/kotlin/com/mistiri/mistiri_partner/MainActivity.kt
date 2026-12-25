package com.mistiri.partner

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.media.AudioAttributes
import android.media.MediaRecorder
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import java.io.File
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val voiceRecorderChannel = "com.mistiri.partner/voice_recorder"
    private var mediaRecorder: MediaRecorder? = null
    private var recordingPath: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager =
                getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val ringtoneAttributes = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_NOTIFICATION_RINGTONE)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            val calls = NotificationChannel(
                "incoming_calls",
                "Incoming calls",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Incoming customer and partner calls"
                enableVibration(true)
                setSound(Settings.System.DEFAULT_NOTIFICATION_URI, ringtoneAttributes)
            }
            val jobs = NotificationChannel(
                "job_alerts",
                "Job alerts",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "New matching service requests"
                enableVibration(true)
            }
            manager.createNotificationChannels(listOf(calls, jobs))
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            voiceRecorderChannel
        ).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "start" -> {
                        val path = call.argument<String>("path")
                            ?: throw IllegalArgumentException("Recording path is required.")
                        startRecording(path)
                        result.success(null)
                    }
                    "stop" -> result.success(stopRecording())
                    "cancel" -> {
                        cancelRecording()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (error: Exception) {
                result.error("VOICE_RECORDER_ERROR", error.message, null)
            }
        }
    }

    private fun startRecording(path: String) {
        check(mediaRecorder == null) { "A recording is already in progress." }

        val outputFile = File(path)
        outputFile.parentFile?.mkdirs()
        val recorder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            MediaRecorder(this)
        } else {
            @Suppress("DEPRECATION")
            MediaRecorder()
        }

        try {
            recorder.setAudioSource(MediaRecorder.AudioSource.MIC)
            recorder.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            recorder.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            recorder.setOutputFile(path)
            recorder.prepare()
            recorder.start()
            mediaRecorder = recorder
            recordingPath = path
        } catch (error: Exception) {
            recorder.release()
            outputFile.delete()
            throw error
        }
    }

    private fun stopRecording(): String {
        val recorder = mediaRecorder ?: throw IllegalStateException("No recording is active.")
        val path = recordingPath ?: throw IllegalStateException("Recording path is missing.")
        try {
            recorder.stop()
            return path
        } catch (error: RuntimeException) {
            File(path).delete()
            throw error
        } finally {
            recorder.release()
            mediaRecorder = null
            recordingPath = null
        }
    }

    private fun cancelRecording() {
        val recorder = mediaRecorder ?: return
        val path = recordingPath
        try {
            recorder.stop()
        } catch (_: RuntimeException) {
            // The recorder may not have captured enough audio to stop cleanly.
        } finally {
            recorder.release()
            mediaRecorder = null
            recordingPath = null
            if (path != null) File(path).delete()
        }
    }

    override fun onDestroy() {
        cancelRecording()
        super.onDestroy()
    }
}
