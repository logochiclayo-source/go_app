import 'package:speech_to_text/speech_to_text.dart' as stt;

class VoiceService {
  final stt.SpeechToText _stt = stt.SpeechToText();
  bool _available = false;

  /// Inicializa el motor. Retorna true si hay soporte (y permisos concedidos).
  Future<bool> init() async {
    try {
      _available = await _stt.initialize(
        onStatus: (s) {},
        onError: (e) {},
      );
      return _available;
    } catch (_) {
      _available = false;
      return false;
    }
  }

  /// Escucha hasta [seconds] segundos y retorna el texto reconocido (o null si no hay).
  /// [localeId] por defecto 'es_PE'. Puedes usar 'es_ES' si prefieres.
  Future<String?> listenOnce({
    int seconds = 10,
    String localeId = 'es_PE',
  }) async {
    if (!_available) {
      final ok = await init();
      if (!ok) return null;
    }

    final buffer = StringBuffer();
    try {
      await _stt.listen(
        localeId: localeId,
        listenFor: Duration(seconds: seconds),
        pauseFor: const Duration(seconds: 2),
        onResult: (r) {
          if (r.recognizedWords.isNotEmpty) {
            buffer.clear();
            buffer.write(r.recognizedWords);
          }
          if (r.finalResult) {
            _stt.stop();
          }
        },
      );

      // Espera un poquito a que llegue el final
      await Future.delayed(Duration(milliseconds: 400 * (seconds.clamp(1, 15))));
      await _stt.stop();
    } catch (_) {
      // Si ocurre algo, paramos y devolvemos lo que haya
      try { await _stt.stop(); } catch (_) {}
    }

    final text = buffer.toString().trim();
    return text.isEmpty ? null : text;
  }

  Future<void> cancel() async {
    try { await _stt.cancel(); } catch (_) {}
  }

  Future<void> stop() async {
    try { await _stt.stop(); } catch (_) {}
  }
}