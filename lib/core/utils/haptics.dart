import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class TroclyHaptics {
  TroclyHaptics._();
  static Future<void> _run(Future<void> Function() fn) async {
    if (kIsWeb) return;
    try { await fn(); } catch (_) {}
  }
  static Future<void> light() => _run(HapticFeedback.lightImpact);
  static Future<void> selection() => _run(HapticFeedback.selectionClick);
  static Future<void> medium() => _run(HapticFeedback.mediumImpact);
  static Future<void> success() => _run(() async {
    await HapticFeedback.mediumImpact();
    await Future<void>.delayed(const Duration(milliseconds: 90));
    await HapticFeedback.heavyImpact();
  });
  static Future<void> error() => _run(HapticFeedback.vibrate);
}
