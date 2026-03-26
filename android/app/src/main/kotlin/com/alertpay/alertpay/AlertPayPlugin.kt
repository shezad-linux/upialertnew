package com.alertpay.alertpay

import android.content.Context
import android.database.ContentObserver
import android.media.AudioManager
import android.media.audiofx.LoudnessEnhancer
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.annotation.NonNull
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

/**
 * AlertPayPlugin handles system-level operations like audio focus and volume control.
 * By implementing FlutterPlugin, it can be registered in both the main engine 
 * and background isolates, preventing MissingPluginException.
 */
class AlertPayPlugin: FlutterPlugin, MethodCallHandler {
    
    private lateinit var audioChannel: MethodChannel
    private lateinit var volumeChannel: MethodChannel
    private var context: Context? = null
    private var loudnessEnhancer: LoudnessEnhancer? = null
    private var volumeObserver: VolumeObserver? = null
    private var isVolumeMonitoringActive = false
    
    private val AUDIO_CHANNEL_NAME = "com.alertpay.alertpay/audio"
    private val VOLUME_CHANNEL_NAME = "com.alertpay.alertpay/volume"

    override fun onAttachedToEngine(@NonNull flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        context = flutterPluginBinding.applicationContext
        
        audioChannel = MethodChannel(flutterPluginBinding.binaryMessenger, AUDIO_CHANNEL_NAME)
        audioChannel.setMethodCallHandler(this)
        
        volumeChannel = MethodChannel(flutterPluginBinding.binaryMessenger, VOLUME_CHANNEL_NAME)
        volumeChannel.setMethodCallHandler(this)
    }

    override fun onMethodCall(@NonNull call: MethodCall, @NonNull result: Result) {
        val audioManager = context?.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        
        if (audioManager == null) {
            result.error("UNAVAILABLE", "AudioManager not available", null)
            return
        }

        when (call.method) {
            // Audio Focus Methods
            "requestAudioFocus" -> {
                val focusResult = audioManager.requestAudioFocus(
                    null,
                    AudioManager.STREAM_MUSIC,
                    AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK
                )
                result.success(focusResult == AudioManager.AUDIOFOCUS_REQUEST_GRANTED)
            }
            "abandonAudioFocus" -> {
                audioManager.abandonAudioFocus(null)
                result.success(true)
            }
            
            // Volume Methods
            "getCurrentVolume" -> {
                val currentVolume = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
                val maxVolume = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                val volumeRatio = if (maxVolume > 0) currentVolume.toDouble() / maxVolume.toDouble() else 0.0
                result.success(volumeRatio)
            }
            "setVolume" -> {
                val volumeRatio = call.argument<Double>("volume") ?: 0.5
                val maxVolume = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                val targetVolume = (maxVolume * volumeRatio).toInt().coerceIn(0, maxVolume)
                
                audioManager.setStreamVolume(
                    AudioManager.STREAM_MUSIC,
                    targetVolume,
                    0 // No UI flags - silent volume change
                )
                result.success(true)
            }
            "setLoudnessBoost" -> {
                val boostEnabled = call.argument<Boolean>("enabled") ?: false
                
                try {
                    if (boostEnabled) {
                        if (loudnessEnhancer == null) {
                            // Try to create LoudnessEnhancer for global audio session
                            loudnessEnhancer = LoudnessEnhancer(0)
                        }
                        // 5000 millibels = 50 decibels boost (VERY loud, ~200% perception)
                        loudnessEnhancer?.setTargetGain(5000)
                        loudnessEnhancer?.enabled = true
                        
                        // Start volume monitoring when boost is enabled
                        startVolumeMonitoring(audioManager)
                    } else {
                        // Stop volume monitoring when boost is disabled
                        stopVolumeMonitoring()
                        
                        loudnessEnhancer?.enabled = false
                        loudnessEnhancer?.release()
                        loudnessEnhancer = null
                    }
                    result.success(true)
                } catch (e: Exception) {
                    result.error("BOOST_FAILED", e.message, null)
                }
            }
            "setMaxVolume" -> {
                // Boost ALL audio streams to maximum for guaranteed loud TTS
                val streams = listOf(
                    AudioManager.STREAM_MUSIC,
                    AudioManager.STREAM_ALARM,
                    AudioManager.STREAM_NOTIFICATION,
                    AudioManager.STREAM_RING,
                    AudioManager.STREAM_SYSTEM
                )
                
                for (stream in streams) {
                    try {
                        val maxVol = audioManager.getStreamMaxVolume(stream)
                        audioManager.setStreamVolume(stream, maxVol, 0)
                    } catch (e: Exception) {
                        // Some streams may not be controllable
                    }
                }
                result.success(true)
            }
            "getMaxVolume" -> {
                val maxVolume = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                result.success(maxVolume)
            }
            "startVolumeMonitoring" -> {
                startVolumeMonitoring(audioManager)
                result.success(true)
            }
            "stopVolumeMonitoring" -> {
                stopVolumeMonitoring()
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }
    
    private fun startVolumeMonitoring(audioManager: AudioManager) {
        if (isVolumeMonitoringActive) return
        
        val ctx = context ?: return
        
        volumeObserver = VolumeObserver(Handler(Looper.getMainLooper()), audioManager) { volumeRatio ->
            // Notify Flutter about volume change
            volumeChannel.invokeMethod("volumeChanged", volumeRatio)
            
            // If monitoring is active (during announcement), enforce max volume
            if (isVolumeMonitoringActive && volumeRatio < 1.0) {
                val maxVol = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, maxVol, 0)
            }
        }
        
        ctx.contentResolver.registerContentObserver(
            Settings.System.CONTENT_URI,
            true,
            volumeObserver!!
        )
        
        isVolumeMonitoringActive = true
    }
    
    private fun stopVolumeMonitoring() {
        if (!isVolumeMonitoringActive) return
        
        volumeObserver?.let {
            context?.contentResolver?.unregisterContentObserver(it)
        }
        volumeObserver = null
        isVolumeMonitoringActive = false
    }

    override fun onDetachedFromEngine(@NonNull binding: FlutterPlugin.FlutterPluginBinding) {
        stopVolumeMonitoring()
        audioChannel.setMethodCallHandler(null)
        volumeChannel.setMethodCallHandler(null)
        context = null
    }
    
    /**
     * ContentObserver that monitors system volume changes
     */
    inner class VolumeObserver(
        handler: Handler,
        private val audioManager: AudioManager,
        private val onVolumeChanged: (Double) -> Unit
    ) : ContentObserver(handler) {
        
        override fun onChange(selfChange: Boolean) {
            super.onChange(selfChange)
            
            val currentVolume = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
            val maxVolume = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
            val volumeRatio = if (maxVolume > 0) currentVolume.toDouble() / maxVolume.toDouble() else 0.0
            
            onVolumeChanged(volumeRatio)
        }
    }
}
