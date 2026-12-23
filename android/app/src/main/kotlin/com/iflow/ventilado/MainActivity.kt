package com.iflow.ventilado

import android.media.AudioManager
import android.media.ToneGenerator
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    // Volumen de multimedia: suena aunque el teléfono esté en silencio.
    private val tone by lazy { ToneGenerator(AudioManager.STREAM_MUSIC, ToneGenerator.MAX_VOLUME) }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ventilado/beep").setMethodCallHandler { _, result ->
            // Tono continuo: TONE_PROP_BEEP se corta solo a los 35 ms.
            result.success(tone.startTone(ToneGenerator.TONE_DTMF_1, 1000))
        }
    }
}
