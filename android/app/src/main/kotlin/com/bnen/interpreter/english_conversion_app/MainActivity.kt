package com.bnen.interpreter.english_conversion_app

import android.annotation.SuppressLint
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.AudioTrack
import android.media.MediaRecorder
import android.media.audiofx.AcousticEchoCanceler
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

class MainActivity : FlutterActivity() {
    private val methodChannelName = "bnen.live/audio"
    private val captureEventChannelName = "bnen.live/audio_capture"

    private val mainHandler = Handler(Looper.getMainLooper())
    private val playbackExecutor = Executors.newSingleThreadExecutor()

    private var eventSink: EventChannel.EventSink? = null
    private var audioRecord: AudioRecord? = null
    private var echoCanceler: AcousticEchoCanceler? = null
    private var captureThread: Thread? = null
    private val isCapturing = AtomicBoolean(false)

    private val playbackLock = Any()
    private var audioTrack: AudioTrack? = null
    private var currentPlaybackRate = 24000
    private var currentVolume = 1.0f

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, captureEventChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                    stopCapture()
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, methodChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startCapture" -> {
                        val started = startCapture()
                        if (started) {
                            result.success(true)
                        } else {
                            result.error("MIC_ERROR", "মাইক্রোফোন রেকর্ড শুরু করা যায়নি।", null)
                        }
                    }

                    "stopCapture" -> {
                        stopCapture()
                        result.success(true)
                    }

                    "startPlayback" -> {
                        val rate = call.argument<Int>("sampleRate") ?: 24000
                        playbackExecutor.execute { ensureAudioTrack(rate) }
                        result.success(true)
                    }

                    "writePcm" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val rate = call.argument<Int>("sampleRate") ?: 24000
                        if (bytes != null && bytes.isNotEmpty()) {
                            playbackExecutor.execute {
                                val track = ensureAudioTrack(rate)
                                track?.write(bytes, 0, bytes.size, AudioTrack.WRITE_BLOCKING)
                            }
                        }
                        result.success(true)
                    }

                    "clearPlayback" -> {
                        playbackExecutor.execute {
                            synchronized(playbackLock) {
                                audioTrack?.let { track ->
                                    try {
                                        track.pause()
                                        track.flush()
                                        track.play()
                                    } catch (_: Throwable) {
                                    }
                                }
                            }
                        }
                        result.success(true)
                    }

                    "setVolume" -> {
                        val vol = (call.argument<Double>("volume") ?: 1.0).toFloat().coerceIn(0f, 1f)
                        currentVolume = vol
                        synchronized(playbackLock) {
                            try {
                                audioTrack?.setVolume(vol)
                            } catch (_: Throwable) {
                            }
                        }
                        result.success(true)
                    }

                    "stopPlayback" -> {
                        stopPlayback()
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    @SuppressLint("MissingPermission")
    private fun startCapture(): Boolean {
        stopCapture()
        val sampleRate = 16000
        val channelConfig = AudioFormat.CHANNEL_IN_MONO
        val audioFormat = AudioFormat.ENCODING_PCM_16BIT
        val minBuf = AudioRecord.getMinBufferSize(sampleRate, channelConfig, audioFormat)
        if (minBuf <= 0) return false
        val bufferSize = maxOf(minBuf * 2, 4096)

        val recorder = tryCreateAudioRecord(sampleRate, channelConfig, audioFormat, bufferSize)
            ?: return false

        if (recorder.state != AudioRecord.STATE_INITIALIZED) {
            recorder.release()
            return false
        }

        if (AcousticEchoCanceler.isAvailable()) {
            try {
                echoCanceler = AcousticEchoCanceler.create(recorder.audioSessionId)?.apply {
                    enabled = true
                }
            } catch (_: Throwable) {
            }
        }

        audioRecord = recorder
        isCapturing.set(true)
        try {
            recorder.startRecording()
        } catch (_: Throwable) {
            stopCapture()
            return false
        }

        captureThread = Thread({
            val chunk = ByteArray(2048) // ~64ms at 16kHz PCM16 mono
            while (isCapturing.get()) {
                val read = try {
                    recorder.read(chunk, 0, chunk.size)
                } catch (_: Throwable) {
                    break
                }
                if (read > 0) {
                    val payload = if (read == chunk.size) chunk.copyOf() else chunk.copyOf(read)
                    mainHandler.post {
                        eventSink?.success(payload)
                    }
                }
            }
        }, "bnen-pcm-capture").apply { start() }

        return true
    }

    @SuppressLint("MissingPermission")
    private fun tryCreateAudioRecord(
        sampleRate: Int,
        channelConfig: Int,
        audioFormat: Int,
        bufferSize: Int
    ): AudioRecord? {
        val sources = intArrayOf(
            MediaRecorder.AudioSource.VOICE_COMMUNICATION,
            MediaRecorder.AudioSource.MIC
        )
        for (source in sources) {
            try {
                val rec = AudioRecord(source, sampleRate, channelConfig, audioFormat, bufferSize)
                if (rec.state == AudioRecord.STATE_INITIALIZED) {
                    return rec
                }
                rec.release()
            } catch (_: Throwable) {
            }
        }
        return null
    }

    private fun stopCapture() {
        isCapturing.set(false)
        captureThread?.let { thread ->
            try {
                thread.join(250)
            } catch (_: InterruptedException) {
            }
        }
        captureThread = null
        try {
            echoCanceler?.release()
        } catch (_: Throwable) {
        }
        echoCanceler = null
        audioRecord?.let { rec ->
            try {
                if (rec.recordingState == AudioRecord.RECORDSTATE_RECORDING) {
                    rec.stop()
                }
            } catch (_: Throwable) {
            }
            try {
                rec.release()
            } catch (_: Throwable) {
            }
        }
        audioRecord = null
    }

    private fun ensureAudioTrack(sampleRate: Int): AudioTrack? {
        synchronized(playbackLock) {
            if (audioTrack != null && currentPlaybackRate == sampleRate) {
                return audioTrack
            }
            releaseAudioTrackLocked()
            val minBuf = AudioTrack.getMinBufferSize(
                sampleRate,
                AudioFormat.CHANNEL_OUT_MONO,
                AudioFormat.ENCODING_PCM_16BIT
            )
            if (minBuf <= 0) return null
            val bufferSize = maxOf(minBuf * 3, 8192)
            return try {
                val track = AudioTrack.Builder()
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_MEDIA)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                            .build()
                    )
                    .setAudioFormat(
                        AudioFormat.Builder()
                            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                            .setSampleRate(sampleRate)
                            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                            .build()
                    )
                    .setBufferSizeInBytes(bufferSize)
                    .setTransferMode(AudioTrack.MODE_STREAM)
                    .build()
                track.setVolume(currentVolume)
                track.play()
                currentPlaybackRate = sampleRate
                audioTrack = track
                track
            } catch (_: Throwable) {
                null
            }
        }
    }

    private fun releaseAudioTrackLocked() {
        audioTrack?.let { track ->
            try {
                track.pause()
                track.flush()
                track.release()
            } catch (_: Throwable) {
            }
        }
        audioTrack = null
    }

    private fun stopPlayback() {
        playbackExecutor.execute {
            synchronized(playbackLock) {
                releaseAudioTrackLocked()
            }
        }
    }

    override fun onDestroy() {
        stopCapture()
        synchronized(playbackLock) {
            releaseAudioTrackLocked()
        }
        playbackExecutor.shutdownNow()
        super.onDestroy()
    }
}
