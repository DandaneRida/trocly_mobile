import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Retours haptiques Trocly — silencieux sur le Web et en cas d'erreur
/// plateforme. Utiliser pour : favori, offre envoyée, QR scanné, troc validé.
class TroclyHaptics {
  TroclyHaptics._();

  static Future<void> _run(Future<void> Function() fn) async {
    if (kIsWeb) return;
    try {
      await fn();
    } catch (_) {}
  }

  /// Tap léger (favori, chip, sélection).
  static Future<void> light() => _run(HapticFeedback.lightImpact);

  /// Changement de sélection (onglets, filtres, étapes).
  static Future<void> selection() => _run(HapticFeedback.selectionClick);

  /// Action importante (offre envoyée, message envoyé).
  static Future<void> medium() => _run(HapticFeedback.mediumImpact);

  /// Succès fort (QR scanné, troc validé) : double impulsion.
  static Future<void> success() => _run(() async {
        await HapticFeedback.mediumImpact();
        await Future<void>.delayed(const Duration(milliseconds: 90));
        await HapticFeedback.heavyImpact();
      });

  /// Erreur / refus.
  static Future<void> error() => _run(HapticFeedback.vibrate);
}
