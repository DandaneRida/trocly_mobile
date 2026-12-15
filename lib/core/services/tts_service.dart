import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

abstract class TtsGateway {
  Future<void> speak(
    String text, {
    required String language,
    VoidCallback? onComplete,
  });
  Future<void> stop();
}

class RealTtsGateway implements TtsGateway {
  FlutterTts? _tts;

  FlutterTts _ensure() {
    final existing = _tts;
    if (existing != null) return existing;
    final instance = FlutterTts();
    _tts = instance;
    return instance;
  }

  @override
  Future<void> speak(
    String text, {
    required String language,
    VoidCallback? onComplete,
  }) async {
    final clean = text
        .replaceAll(RegExp(r'[«»"✨🇲🇦♻️🎤📷⇄]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (clean.isEmpty) return;

    final tts = _ensure();
    final hasArabic =
        language == 'ar' ||
        language == 'darija' ||
        RegExp(r'[\u0600-\u06FF]').hasMatch(clean);

    try {
      await tts.stop();
      tts.setCompletionHandler(() {
        onComplete?.call();
      });
      tts.setCancelHandler(() {
        onComplete?.call();
      });
      tts.setErrorHandler((_) {
        onComplete?.call();
      });
      await tts.setLanguage(hasArabic ? 'ar' : 'fr-FR');
      await tts.setSpeechRate(kIsWeb ? 0.95 : 0.5);
      await tts.setPitch(1.0);
      await tts.speak(clean);
    } catch (e) {
      debugPrint('TTS playback skipped: $e');
      onComplete?.call();
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _tts?.stop();
    } catch (_) {}
  }
}
