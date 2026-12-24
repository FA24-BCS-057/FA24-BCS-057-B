package pk.edu.comsats.fa24bcs057.prism_citadel_breaker_057

import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.SoundPool
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "prism_citadel_057/audio"
    private var soundPool: SoundPool? = null
    private val soundIds = mutableMapOf<String, Int>()
    private var bgmPlayer: MediaPlayer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initAudioPool()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "playSfx" -> {
                        val name = call.argument<String>("name") ?: ""
                        val volume = (call.argument<Double>("volume") ?: 0.85).toFloat()
                        playEffect(name, volume)
                        result.success(null)
                    }
                    "startBgm" -> {
                        val volume = (call.argument<Double>("volume") ?: 0.35).toFloat()
                        startBackgroundMusic(volume)
                        result.success(null)
                    }
                    "stopBgm" -> {
                        stopBackgroundMusic()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun initAudioPool() {
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

        soundPool = SoundPool.Builder()
            .setMaxStreams(10)
            .setAudioAttributes(attributes)
            .build()

        val effects = listOf("shoot", "bounce", "break", "powerup", "victory", "gameover")
        for (effect in effects) {
            try {
                val fd = assets.openFd("flutter_assets/assets/audio/$effect.wav")
                val id = soundPool?.load(fd, 1)
                if (id != null) {
                    soundIds[effect] = id
                }
                fd.close()
            } catch (_: Exception) {
                // Gracefully skip missing audio asset if not bundled in unit context
            }
        }
    }

    private fun playEffect(name: String, volume: Float) {
        val id = soundIds[name] ?: return
        soundPool?.play(id, volume, volume, 1, 0, 1.0f)
    }

    private fun startBackgroundMusic(volume: Float) {
        try {
            if (bgmPlayer == null) {
                val fd = assets.openFd("flutter_assets/assets/audio/bgm.wav")
                bgmPlayer = MediaPlayer().apply {
                    setDataSource(fd.fileDescriptor, fd.startOffset, fd.length)
                    isLooping = true
                    setVolume(volume, volume)
                    prepare()
                }
                fd.close()
            }
            bgmPlayer?.setVolume(volume, volume)
            if (bgmPlayer?.isPlaying == false) {
                bgmPlayer?.start()
            }
        } catch (_: Exception) {
            // Gracefully ignore audio focus or missing asset errors
        }
    }

    private fun stopBackgroundMusic() {
        try {
            if (bgmPlayer?.isPlaying == true) {
                bgmPlayer?.pause()
            }
        } catch (_: Exception) {
        }
    }

    override fun onPause() {
        super.onPause()
        stopBackgroundMusic()
    }

    override fun onDestroy() {
        super.onDestroy()
        bgmPlayer?.release()
        bgmPlayer = null
        soundPool?.release()
        soundPool = null
    }
}
