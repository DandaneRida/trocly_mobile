import 'package:shared_preferences/shared_preferences.dart';

/// Service de parrainage (« Inviter un ami ») — génère un code de parrainage
/// stable par utilisateur et mémorise un code reçu via deep link.
class ReferralService {
  ReferralService._();

  static const String _pendingKey = 'trocly_pending_referral_code';

  static String codeForUser(String userId) {
    final clean = userId.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
    if (clean.isEmpty) return 'TRC-MAROC1';
    final suffix = clean.length >= 6
        ? clean.substring(0, 6)
        : clean.padRight(6, 'X');
    return 'TRC-$suffix';
  }

  static String inviteUrl(String code) {
    return 'https://lhassanoubihi.github.io/?ref=${Uri.encodeComponent(code)}';
  }

  static String shareMessage({
    required String code,
    required bool isArabic,
  }) {
    final url = inviteUrl(code);
    if (isArabic) {
      return 'جرّب تطبيق Trocly للمقايضة بدون نقود في المغرب! 🇲🇦♻️\n'
          'استعمل رمز الدعوة الخاص بي: $code\n$url';
    }
    return 'Découvre Trocly, l’appli marocaine de troc 100 % sans argent ! 🇲🇦♻️\n'
        'Utilise mon code d’invitation : $code\n$url';
  }

  static Future<void> savePendingReferral(String code) async {
    final trimmed = code.trim().toUpperCase();
    if (trimmed.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pendingKey, trimmed);
  }

  static Future<String?> getPendingReferral() async {
    final prefs = await SharedPreferences.getInstance();
    final val = prefs.getString(_pendingKey);
    return (val != null && val.trim().isNotEmpty) ? val.trim() : null;
  }
}
