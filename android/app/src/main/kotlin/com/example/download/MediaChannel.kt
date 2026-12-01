package com.example.download

import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.ByteBuffer
import java.util.concurrent.Executors

/** Lossless remux of one video + one audio file via MediaMuxer (no re-encoding). */
class MediaChannel private constructor() : MethodChannel.MethodCallHandler {

    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "mux") {
            result.notImplemented()
            return
        }
        val video = call.argument<String>("video")
        val audio = call.argument<String>("audio")
        val output = call.argument<String>("output")
        if (video == null || audio == null || output == null) {
            result.error("bad_args", "video, audio and output are required", null)
            return
        }
        executor.execute {
            try {
                mux(video, audio, output)
                mainHandler.post { result.success(null) }
            } catch (e: Exception) {
                File(output).delete()
                mainHandler.post { result.error("mux_failed", e.javaClass.simpleName, null) }
            }
        }
    }

    private fun mux(videoPath: String, audioPath: String, outputPath: String) {
        val videoExtractor = MediaExtractor()
        val audioExtractor = MediaExtractor()
        var muxer: MediaMuxer? = null
        var started = false
        try {
            videoExtractor.setDataSource(videoPath)
            audioExtractor.setDataSource(audioPath)

            val videoTrack = findTrack(videoExtractor, "video/")
            val audioTrack = findTrack(audioExtractor, "audio/")
            require(videoTrack >= 0) { "no video track" }
            require(audioTrack >= 0) { "no audio track" }

            val container = if (outputPath.endsWith(".webm", ignoreCase = true)) {
                MediaMuxer.OutputFormat.MUXER_OUTPUT_WEBM
            } else {
                MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4
            }
            muxer = MediaMuxer(outputPath, container)

            val outVideo = muxer.addTrack(videoExtractor.getTrackFormat(videoTrack))
            val outAudio = muxer.addTrack(audioExtractor.getTrackFormat(audioTrack))
            muxer.start()
            started = true

            copySamples(videoExtractor, videoTrack, muxer, outVideo)
            copySamples(audioExtractor, audioTrack, muxer, outAudio)
        } finally {
            videoExtractor.release()
            audioExtractor.release()
            muxer?.let {
                try {
                    if (started) it.stop()
                } catch (_: IllegalStateException) {
                    // Nothing was written; the caller deletes the output.
                } finally {
                    it.release()
                }
            }
        }
    }

    private fun findTrack(extractor: MediaExtractor, mimePrefix: String): Int {
        for (i in 0 until extractor.trackCount) {
            val mime = extractor.getTrackFormat(i).getString(MediaFormat.KEY_MIME)
            if (mime != null && mime.startsWith(mimePrefix)) return i
        }
        return -1
    }

    private fun copySamples(
        extractor: MediaExtractor,
        sourceTrack: Int,
        muxer: MediaMuxer,
        destTrack: Int,
    ) {
        extractor.selectTrack(sourceTrack)
        val format = extractor.getTrackFormat(sourceTrack)
        val bufferSize = if (format.containsKey(MediaFormat.KEY_MAX_INPUT_SIZE)) {
            maxOf(format.getInteger(MediaFormat.KEY_MAX_INPUT_SIZE), DEFAULT_BUFFER)
        } else {
            DEFAULT_BUFFER
        }
        val buffer = ByteBuffer.allocate(bufferSize)
        val info = MediaCodec.BufferInfo()
        while (true) {
            buffer.clear()
            val size = extractor.readSampleData(buffer, 0)
            if (size < 0) break
            val flags = if (extractor.sampleFlags and MediaExtractor.SAMPLE_FLAG_SYNC != 0) {
                MediaCodec.BUFFER_FLAG_KEY_FRAME
            } else {
                0
            }
            info.set(0, size, extractor.sampleTime, flags)
            muxer.writeSampleData(destTrack, buffer, info)
            extractor.advance()
        }
        extractor.unselectTrack(sourceTrack)
    }

    companion object {
        private const val CHANNEL = "app.vidglass/media"
        private const val DEFAULT_BUFFER = 1 shl 20

        fun register(messenger: BinaryMessenger) {
            MethodChannel(messenger, CHANNEL).setMethodCallHandler(MediaChannel())
        }
    }
}